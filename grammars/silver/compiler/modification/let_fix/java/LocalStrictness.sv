grammar silver:compiler:modification:let_fix:java;

import silver:compiler:modification:let_fix;
import silver:compiler:definition:flow:env only lexicalLocalUses;
import silver:compiler:translation:java:core;

{--
 - Local strictness: lets and patterns bind each of their locals to a thunk,
 - `final common.Thunk<T> __SV_LOCAL_x = new common.Thunk<T>(...);`. A thunk is only needed if the
 - local is used more than once, or somewhere it may be evaluated more than once. So in each scope
 - (the body of a let, or the arm of a pattern), we:
 -  - drop the declaration of a local that the scope's Java never refers to;
 -  - inline the right-hand side of a local that's used exactly once, where it's evaluated at
 -    most once, in the same Java scope: `x.eval()` becomes `((T)(rhs))`, and a lazy `x` becomes
 -    a new thunk of `rhs`. Either way, `rhs` is evaluated at the same point it would have been.
 -
 - One difference is visible to impure code: a thunk only keeps its value if its evaluation
 - succeeds. If x's one use sits in another thunk that outlives the scope (e.g. a lazy argument of
 - a constructor), and that thunk fails after evaluating x, then forcing it again (after catching
 - the error, e.g. with silver:reflect's getSynthesized) evaluates `rhs` again, where x's own
 - thunk would have kept its value. For pure code this only costs time; genInt, unsafeTrace and
 - the like run again. Avoiding this would mean not inlining into any thunk the scope creates,
 - which is most of the uses we inline.
 -
 - Which uses are evaluated at most once comes from the lexicalLocalUses analysis. That relies on
 - an invariant of the translation (see LocalUses.sv in silver:compiler:definition:flow:env). We
 - also count the local's occurrences in the Java we're about to emit. If there are none, we drop
 - the local, whatever the analysis says, since no Java can refer to it (e.g. it's only used in a
 - note, which is only emitted at origin sites, and there may be none). Otherwise we only inline it
 - if the count agrees with the analysis (one use, evaluated at most once); else we keep its
 - thunk, which is always correct. This catches a template that emits a child twice, but not one
 - that wraps a child in a barrier the analysis doesn't know about.
 -
 - Dropping closures and inlining move Java into other methods, and can nest anonymous classes
 - more deeply, so we bound both: see localInlineMaxChars, localInPlaceMaxChars and
 - localInlineMaxDepth.
 -}

{--
 - The declaration of a local's thunk, which a let or a pattern would emit.
 -
 - @param fName  The full name of the local (see makeLocalValueName)
 - @param rhs  The Java expression the thunk evaluates
 - @param ty  The local's Java type
 - @param pre  Java to emit before the declaration, if it's kept (e.g. an annotation)
 -}
data LocalBinding = localBinding fName::String rhs::String ty::String pre::String;

fun renderLocalBinding String ::= b::LocalBinding =
  case b of localBinding(fn, rhs, ty, pre) -> pre ++ makeSpecialLocalBinding(fn, rhs, ty) end;

{-- The locals a let binds, in order. -}
monoid attribute localBindings :: [LocalBinding];
attribute localBindings occurs on AssignExpr;
propagate localBindings on AssignExpr;

{--
 - The most Java, in characters, that local strictness may move into a method from the methods of
 - other classes (thunks and closures), in one step. We:
 -  - only inline a local if the method around its use (the scope's own method, unless the use
 -    is in a nested class, e.g. another thunk) has at most this much Java after inlining it.
 -    This keeps a chain of lets, each used once, from adding up to one method;
 -  - only drop the closure of a let in return position, so that its Java goes before and in the
 -    return (see hoistedTranslation), if that Java is at most this long;
 -  - only leave the bodies of a match's arms in the match's eval method if they add up to at
 -    most this long; if not, each arm's body that's longer than its share goes in a closure of
 -    its own (see matchPrimitiveReal). The case compiler gives each arm a let (of __match_fail),
 -    whose closure used to keep each arm's body in a method of its own.
 - So each of these makes a method at most about this much bigger (8000 characters of Java are a
 - few KB of bytecode), which keeps it within what javac (64KB of bytecode) and the JIT (8000
 - bytes) take, unless it was close already. A method has one return, or one per arm of a match,
 - but it can have any number of lets elsewhere, whose Java we bound much more tightly: see
 - localInPlaceMaxChars.
 - We only count the Java that would really be in the method (see javaMethodLength), and not the
 - bodies of the anonymous classes in it (e.g. the thunks of lazy arguments, or the PatternLazy of
 - a match), which are methods of their own wherever they are. Keeping a closure that we didn't
 - need to costs two frames of Java stack (Thunk.eval and the closure's eval) each time it runs,
 - which adds up in a deep recursion: e.g. composeSubst's case compiles to a few lets around a
 - match whose arms are matches, and the type checker composes substitutions as deep as a long
 - expression.
 -}
global localInlineMaxChars :: Integer = 8000;

{--
 - The most Java, in characters, that a let that isn't in return position may put in the method
 - around it (as javaMethodLength counts it), rather than in a closure, once it has no locals left
 - to declare. A method can have any number of such lets in its strict subexpressions (e.g. the
 - branches of a chain of ifs, or the operands of `+`), each of which had a closure before local
 - strictness, so we can only bound what each one adds to the method, not what they add up to.
 - Such a closure costs the method about 100 characters of Java
 - (`new common.Thunk<T>(new common.Thunk.Evaluable<T>() { ... }).eval()`), so this keeps those
 - lets from making a method more than a few times bigger than it was: 500 characters of Java are
 - about 150 bytes of bytecode, so it takes hundreds of these lets to make a method too big for
 - javac, and dozens to make it too big for the JIT. Most such lets are smaller than this anyway
 - (e.g. a case whose scrutinee and failure are inlined is mostly its match's PatternLazy).
 -}
global localInPlaceMaxChars :: Integer = 500;

{--
 - About how much of the Java `s` (an expression, or declarations) is in the method it's in, in
 - characters: all of it but the bodies of the anonymous classes (and lambdas) in it, which are
 - methods of their own. We skip string and character literals and comments, and if the braces
 - or parentheses in the rest don't match, we give up and count all of `s`. This is only a
 - heuristic; it doesn't matter for correctness.
 -}
fun javaMethodLength Integer ::= s::String = javaMethodScan(s, -1);

{--
 - About how much Java is in the innermost method (or lambda) body in `s` around index `i`,
 - counted as javaMethodLength counts it; or nothing() if `i` is in none, but at the top level of
 - `s` (or if we give up).
 -}
fun javaMethodLengthAround Maybe<Integer> ::= s::String  i::Integer =
  let n::Integer = javaMethodScan(s, i)
  in if n < 0 then nothing() else just(n)
  end;

{--
 - For javaMethodLength (if `i` is -1) and javaMethodLengthAround (if `i` is an index in `s`,
 - giving -1 for nothing()). A { starts a method of its own (the body of a class, a method or a
 - lambda) unless it follows a ] (an array initializer), the ) of an if, while or the like, or
 - else, try, finally or do (a block of statements, e.g. an arm of a match). The Java in a block
 - or an array initializer is in the method around it.
 - (Silver can only see a string one character at a time by recursion, as deep as the string is
 - long, so this is Java.)
 -}
function javaMethodScan
Integer ::= s::String  i::Integer
{
  return if i < 0 then length(s) else -1;
} foreign {
  -- Character codes: 10 \n, 34 ", 39 ', 40 (, 41 ), 42 *, 47 /, 92 \, 93 ], 123 {, 125 }.
  "java" : return "Integer.valueOf(((java.util.function.ToIntBiFunction<String, Integer>)(jmlS, jmlAt) -> { int jmlN = jmlS.length(), jmlP = jmlAt, jmlPrev = 0, jmlTopInner = 0, jmlParens = 0, jmlTarget = -2; boolean jmlControl = false; java.util.BitSet jmlParenControl = new java.util.BitSet(); java.util.ArrayList<int[]> jmlBraces = new java.util.ArrayList<>(); java.util.Set<String> jmlControlWords = java.util.Set.of(\"if\", \"while\", \"for\", \"switch\", \"catch\", \"synchronized\"); java.util.Set<String> jmlBlockWords = java.util.Set.of(\"else\", \"try\", \"finally\", \"do\"); java.util.function.IntFunction<String> jmlWordBefore = (jmlJ) -> { int jmlE = jmlJ; while (jmlE > 0 && Character.isWhitespace(jmlS.charAt(jmlE - 1))) jmlE--; int jmlB = jmlE; while (jmlB > 0 && Character.isJavaIdentifierPart(jmlS.charAt(jmlB - 1))) jmlB--; return jmlS.substring(jmlB, jmlE); }; for (int jmlI = 0; jmlI < jmlN; jmlI++) { if (jmlTarget == -2 && jmlP >= 0 && jmlI >= jmlP) { jmlTarget = -1; for (int jmlK = jmlBraces.size() - 1; jmlK >= 0 && jmlTarget == -1; jmlK--) if (jmlBraces.get(jmlK)[1] == 1) jmlTarget = jmlK; if (jmlTarget == -1) return -1; } int jmlC = jmlS.charAt(jmlI); if (jmlC == 34 || jmlC == 39) { for (jmlI++; jmlI < jmlN && jmlS.charAt(jmlI) != jmlC; jmlI++) { if (jmlS.charAt(jmlI) == 92) jmlI++; } } else if (jmlC == 47 && jmlI + 1 < jmlN && jmlS.charAt(jmlI + 1) == 47) { while (jmlI + 1 < jmlN && jmlS.charAt(jmlI + 1) != 10) jmlI++; continue; } else if (jmlC == 47 && jmlI + 1 < jmlN && jmlS.charAt(jmlI + 1) == 42) { for (jmlI += 2; jmlI + 1 < jmlN && !(jmlS.charAt(jmlI) == 42 && jmlS.charAt(jmlI + 1) == 47); jmlI++) {} jmlI++; continue; } else if (jmlC == 40) { jmlParenControl.set(jmlParens++, jmlControlWords.contains(jmlWordBefore.apply(jmlI))); } else if (jmlC == 41) { if (jmlParens == 0) return jmlP < 0 ? jmlN : -1; jmlControl = jmlParenControl.get(--jmlParens); } else if (jmlC == 123) { boolean jmlBlock = jmlPrev == 93 || (jmlPrev == 41 && jmlControl) || jmlBlockWords.contains(jmlWordBefore.apply(jmlI)); jmlBraces.add(new int[]{jmlI, jmlBlock ? 0 : 1, 0}); } else if (jmlC == 125) { if (jmlBraces.isEmpty()) return jmlP < 0 ? jmlN : -1; int jmlK = jmlBraces.size() - 1; int[] jmlB = jmlBraces.remove(jmlK); if (jmlB[1] == 1) { if (jmlK == jmlTarget) return jmlI - jmlB[0] - 1 - jmlB[2]; int jmlO = jmlK - 1; while (jmlO >= 0 && jmlBraces.get(jmlO)[1] == 0) jmlO--; if (jmlO >= 0) jmlBraces.get(jmlO)[2] += jmlI - jmlB[0] + 1; else jmlTopInner += jmlI - jmlB[0] + 1; } } if (!Character.isWhitespace(jmlC)) jmlPrev = jmlC; } return jmlP >= 0 ? -1 : jmlBraces.isEmpty() && jmlParens == 0 ? jmlN - jmlTopInner : jmlN; }).applyAsInt(%s%.toString(), %i%))";
}

{--
 - The deepest, in braces, that a local's use may be in its scope's Java, for us to inline it.
 - Inlining moves the local's right-hand side from its own thunk to where it's used, which can be
 - inside other anonymous classes (e.g. the thunks of lazy arguments), and so can nest the
 - anonymous classes in the right-hand side more deeply. javac names a nested anonymous class
 - after the classes around it (Outer$1$1$2), and its class file must fit in a file name (often
 - 255 bytes), so deep nesting can stop javac from writing it.
 - Every anonymous class in a scope's Java opens at least two braces (its body and its method's),
 - so this keeps inlining from moving a right-hand side more than half this many classes deeper
 - than its own thunk was. That can still add up if a right-hand side that's inlined has its own
 - lets that were inlined. (We count braces in string literals too, so this is only a heuristic;
 - it doesn't matter for correctness.)
 -}
global localInlineMaxDepth :: Integer = 16;

{-- How deeply `s` (a prefix of some Java) leaves us nested in braces. -}
fun braceDepth Integer ::= s::String =
  -- The number of {'s less the number of }'s.
  length(substitute("}", "", s)) - length(substitute("{", "", s));

{-- How many times `needle` occurs in `hay`: 0, 1, or 2 (meaning two or more). -}
fun occurrencesIn Integer ::= needle::String  hay::String =
  let i::Integer = indexOf(needle, hay)
  in if i == -1 then 0 else if i == lastIndexOf(needle, hay) then 1 else 2
  end;

{--
 - Applies local strictness to the locals `bs` that one scope binds.
 -
 - @param inlineOk  Whether we may inline these locals; if not, we only drop the unused ones
 - @param uses  The lexicalLocalUses of the scope's body
 - @param bs  The locals the scope binds, in order
 - @param body  The Java of the scope's body: the statements to emit before it (from lets
 -   hoisted out of it, see hoistedTranslation), and its value
 - @return The locals to keep, in order, and the body with the inlined locals substituted in
 -}
fun bindScope ([LocalBinding], (String, String)) ::=
    inlineOk::Boolean  uses::[(String, Boolean)]  bs::[LocalBinding]  body::(String, String) =
  foldr(emitLocalBinding(inlineOk, uses, _, _), ([], body), bs);

{-- Drops, inlines or keeps one local `b`, given what's left of its scope `acc`. -}
function emitLocalBinding
([LocalBinding], (String, String)) ::=
  inlineOk::Boolean  uses::[(String, Boolean)]  b::LocalBinding  acc::([LocalBinding], (String, String))
{
  local fn :: String = case b of localBinding(n, _, _, _) -> n end;
  local rhs :: String = case b of localBinding(_, r, _, _) -> r end;
  local ty :: String = case b of localBinding(_, _, t, _) -> t end;
  local stmts :: String = fst(snd(acc));
  local expr :: String = snd(snd(acc));

  -- The analysis: whether each reference to the local in the body is evaluated at most once.
  local analyzed :: [Boolean] = lookupAll(fn, uses);

  -- The Java: how many times the local occurs in the body (0, 1 or 2+), and how many of those
  -- are strict. This counts any name the local's name is a prefix of too, so it may count too
  -- many, but never too few.
  local name :: String = makeLocalValueName(fn);
  local strictRef :: String = name ++ ".eval()";
  local refs :: Integer = occurrencesIn(name, stmts) + occurrencesIn(name, expr);
  local strictRefs :: Integer = occurrencesIn(strictRef, stmts) + occurrencesIn(strictRef, expr);
  -- Where the local's one use is: in the statements, or else in the expression, at useIndex.
  -- The statements are whole statements, so they leave the expression unnested.
  local useInStmts :: Boolean = indexOf(name, stmts) != -1;
  local useText :: String = if useInStmts then stmts else expr;
  local useIndex :: Integer = indexOf(name, useText);
  -- How deep the use is nested in braces in the body (see localInlineMaxDepth).
  local useDepth :: Integer = braceDepth(substring(0, useIndex, useText));

  local keep :: ([LocalBinding], (String, String)) = (b :: fst(acc), snd(acc));
  local drop :: ([LocalBinding], (String, String)) = acc;
  -- A strict use gets the value with the same Java type as `x.eval()` (which matters if the
  -- consumer calls a method on it, and rhs is e.g. an int); a lazy one, a new thunk.
  local target :: String = if strictRefs == 1 then strictRef else name;
  local replacement :: String =
    if strictRefs == 1 then s"((${ty})(${rhs}))" else wrapThunkText(rhs, ty);
  local inline :: ([LocalBinding], (String, String)) =
    (fst(acc), (substitute(target, replacement, stmts), substitute(target, replacement, expr)));
  -- How much Java is in the method around the use (see localInlineMaxChars): the scope's own
  -- method, unless the use is in a nested class (e.g. the thunk of a lazy argument, or a match's
  -- PatternLazy). Inlining puts replacement there, in place of the use.
  local useMethodLength :: Integer =
    case javaMethodLengthAround(useText, useIndex) of
    | just(n) -> n
    | nothing() -> javaMethodLength(stmts) + javaMethodLength(expr)
    end;
  local fits :: Boolean = useMethodLength + javaMethodLength(replacement) <= localInlineMaxChars;

  return
    -- Nothing refers to it.
    if refs == 0 then drop
    -- Used more than once, or under a barrier (or the Java refers to it, and the analysis doesn't
    -- know why).
    else if analyzed != [true] then keep
    else if inlineOk && refs == 1 && useDepth <= localInlineMaxDepth && fits then inline
    else keep;
}
