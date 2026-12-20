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
 - other classes (thunks and closures), in one step. All of a scope's Java that isn't in a nested
 - class (e.g. another thunk) ends up in one method, so we:
 -  - only inline a local if the scope's Java, after inlining it, is at most this long. This keeps
 -    a chain of lets, each used once, from adding up to one method;
 -  - only drop the closure of a let in return position, so that its Java goes before and in the
 -    return (see hoistedTranslation), if the part of that Java in its closure's method (its
 -    javaMethodLength) is at most this long;
 -  - only leave the bodies of a match's arms in the match's eval method if the parts of them in
 -    that method add up to at most this long; if not, each arm's body that's longer than its
 -    share goes in a closure of its own (see matchPrimitiveReal). The case compiler gives each arm
 -    a let (of __match_fail), whose closure used to keep each arm's body in a method of its own.
 - So each of these makes a method at most about this much bigger (8000 characters of Java are a
 - few KB of bytecode), which keeps it within what javac (64KB of bytecode) and the JIT (8000
 - bytes) take, unless it was close already. A method has one return, or one per arm of a match,
 - but it can have any number of lets elsewhere, whose Java we bound much more tightly: see
 - localInPlaceMaxChars.
 - The last two only count the Java that would really move, and not the bodies of anonymous
 - classes in it (e.g. the thunks of lazy arguments, or the PatternLazy of a match), which are
 - methods of their own wherever they are. Keeping a closure that we didn't need to costs two
 - frames of Java stack (Thunk.eval and the closure's eval) each time it runs, which adds up in
 - a deep recursion: e.g. composeSubst's case compiles to a few lets around a match whose arms
 - are matches, and the type checker composes substitutions as deep as a long expression.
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
 - methods of their own. A { after a ] starts an array initializer, which isn't. We skip string
 - and character literals and comments, and if the braces in the rest don't match, we give up
 - and count all of `s`. This is only a heuristic; it doesn't matter for correctness.
 - (Silver can only see a string one character at a time by recursion, as deep as the string is
 - long, so this is Java.)
 -}
function javaMethodLength
Integer ::= s::String
{
  return length(s);
} foreign {
  -- Character codes: 10 \n, 34 ", 39 ', 42 *, 47 /, 92 \, 93 ], 123 {, 125 }.
  "java" : return "Integer.valueOf(((java.util.function.ToIntFunction<String>)(jmlS) -> { int jmlN = jmlS.length(), jmlInner = 0, jmlOwn = 0, jmlTop = 0, jmlStart = 0, jmlPrev = 0; java.util.BitSet jmlStack = new java.util.BitSet(); for (int jmlI = 0; jmlI < jmlN; jmlI++) { int jmlC = jmlS.charAt(jmlI); if (jmlC == 34 || jmlC == 39) { for (jmlI++; jmlI < jmlN && jmlS.charAt(jmlI) != jmlC; jmlI++) { if (jmlS.charAt(jmlI) == 92) jmlI++; } } else if (jmlC == 47 && jmlI + 1 < jmlN && jmlS.charAt(jmlI + 1) == 47) { while (jmlI + 1 < jmlN && jmlS.charAt(jmlI + 1) != 10) jmlI++; continue; } else if (jmlC == 47 && jmlI + 1 < jmlN && jmlS.charAt(jmlI + 1) == 42) { for (jmlI += 2; jmlI + 1 < jmlN && !(jmlS.charAt(jmlI) == 42 && jmlS.charAt(jmlI + 1) == 47); jmlI++) {} jmlI++; continue; } else if (jmlC == 123) { boolean jmlMethod = jmlPrev != 93; jmlStack.set(jmlTop++, jmlMethod); if (jmlMethod && jmlOwn++ == 0) jmlStart = jmlI; } else if (jmlC == 125) { if (jmlTop == 0) return jmlN; if (jmlStack.get(--jmlTop) && --jmlOwn == 0) jmlInner += jmlI - jmlStart + 1; } if (!Character.isWhitespace(jmlC)) jmlPrev = jmlC; } return jmlTop == 0 ? jmlN - jmlInner : jmlN; }).applyAsInt(%s%.toString()))";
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
  -- How deep the local's one use is nested in braces in the body (see localInlineMaxDepth).
  -- The statements are whole statements, so they leave the expression unnested.
  local useDepth :: Integer =
    let i::Integer = indexOf(name, stmts)
    in braceDepth(if i != -1 then substring(0, i, stmts) else substring(0, indexOf(name, expr), expr))
    end;

  local keep :: ([LocalBinding], (String, String)) = (b :: fst(acc), snd(acc));
  local drop :: ([LocalBinding], (String, String)) = acc;
  -- A strict use gets the value with the same Java type as `x.eval()` (which matters if the
  -- consumer calls a method on it, and rhs is e.g. an int); a lazy one, a new thunk.
  local target :: String = if strictRefs == 1 then strictRef else name;
  local replacement :: String =
    if strictRefs == 1 then s"((${ty})(${rhs}))" else wrapThunkText(rhs, ty);
  local inline :: ([LocalBinding], (String, String)) =
    (fst(acc), (substitute(target, replacement, stmts), substitute(target, replacement, expr)));
  local fits :: Boolean = length(stmts) + length(expr) + length(rhs) <= localInlineMaxChars;

  return
    -- Nothing refers to it.
    if refs == 0 then drop
    -- Used more than once, or under a barrier (or the Java refers to it, and the analysis doesn't
    -- know why).
    else if analyzed != [true] then keep
    else if inlineOk && refs == 1 && fits && useDepth <= localInlineMaxDepth then inline
    else keep;
}
