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
 - Which uses are evaluated at most once comes from the lexicalLocalUses analysis. We only drop or
 - inline a local when the analysis agrees with the Java we're about to emit; otherwise we keep
 - its thunk, which is always correct.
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
 - The most Java, in characters, that a scope may have after we inline a local into it.
 - Inlining moves a right-hand side from its thunk's eval() method into the method that uses the
 - local, and all of a scope's Java that isn't in a nested class (e.g. another thunk) ends up in
 - one method, along with the lets hoisted into the scope (see hoistedTranslation). So this bounds
 - how much inlining can add to a method through one scope, and keeps a chain of lets, each used
 - once, from adding up to a method that's too big for javac (64KB of bytecode) or the JIT.
 - It doesn't bound what several scopes add to one method, e.g. the arms of one match, or lets in
 - the operands of one `+`: each of those can add up to this much.
 -}
global localInlineMaxChars :: Integer = 8000;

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
  -- are strict. We only look when the analysis says the local is unused or used once, since this
  -- flattens the body's text.
  local name :: String = makeLocalValueName(fn);
  local strictRef :: String = name ++ ".eval()";
  local refs :: Integer = occurrencesIn(name, stmts) + occurrencesIn(name, expr);
  local strictRefs :: Integer = occurrencesIn(strictRef, stmts) + occurrencesIn(strictRef, expr);

  local keep :: ([LocalBinding], (String, String)) = (b :: fst(acc), snd(acc));
  local drop :: ([LocalBinding], (String, String)) = acc;
  -- A strict use gets the value with the same Java type as `x.eval()`; a lazy one, a new thunk.
  local target :: String = if strictRefs == 1 then strictRef else name;
  local replacement :: String =
    if strictRefs == 1 then s"((${ty})(${rhs}))" else wrapThunkText(rhs, ty);
  local inline :: ([LocalBinding], (String, String)) =
    (fst(acc), (substitute(target, replacement, stmts), substitute(target, replacement, expr)));
  local fits :: Boolean = length(stmts) + length(expr) + length(rhs) <= localInlineMaxChars;

  return
    if null(analyzed) then (if refs == 0 then drop else keep)
    -- Used more than once, or under a barrier.
    else if analyzed != [true] then keep
    else if refs == 0 then drop
    else if inlineOk && refs == 1 && fits then inline
    else keep;
}
