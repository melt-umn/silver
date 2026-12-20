grammar silver:compiler:definition:flow:env;

-- `import` is file-local, and `propagate` only covers the productions visible in this file,
-- so these repeat the imports of Expr.sv.
import silver:compiler:definition:type:syntax;
import silver:compiler:definition:type;
import silver:compiler:modification:copper;
import silver:compiler:modification:primitivepattern;
import silver:compiler:modification:let_fix;
import silver:compiler:modification:lambda_fn;
import silver:compiler:modification:concisefunctions;

{--
 - The references to lexical locals (let bindings and pattern variables) in this tree, keyed by
 - the local's full name (its fName). The Boolean is true iff the reference is evaluated at most
 - once per evaluation of this tree, in the same Java scope (the same `context` and `originCtx`).
 - References in the right-hand side of a let binding that the let's body never uses aren't
 - included, since the translation drops that binding.
 -
 - The Java translation uses this to decide which local thunks it can inline or drop
 - (see silver:compiler:modification:let_fix:java, LocalStrictness.sv).
 -
 - References below these barriers are marked false:
 -  - lambda bodies, since NodeFactory.invoke may run many times, and rebinds originCtx;
 -  - inherited attribute values in `decorate ... with`, which become common.Lazy objects that
 -    rebind context and originCtx;
 -  - the notes of attachNote, which are pasted into every origin context under them.
 -
 - The translation relies on this invariant: every reference to a local in the Java of an Expr
 - is a reference this attribute lists, and sits under a barrier iff it's marked false.
 - Productions get this attribute from their forward, so a forwarding production that overrides
 - `translation` must emit each child at most once, and under no Java construct that its forward
 - lacks (a lambda, a common.Lazy, a loop, or anything else that may run its child's Java more
 - than once, or with another context or originCtx). An override that needs such a construct must
 - also give an equation for this attribute, marking its child's references false with
 - markUnsafeUses, as lambdap does below.
 - The translation only partly checks this: it keeps a local's thunk when the Java mentions the
 - local more often than this attribute lists it (e.g. a child emitted twice), but it can't tell
 - whether a reference sits under a barrier.
 -}
monoid attribute lexicalLocalUses :: [(String, Boolean)];

attribute lexicalLocalUses occurs on
  Expr, ExprInhs, ExprInh, Exprs, AppExprs, AppExpr, AnnoAppExprs, AnnoExpr,
  PrimPatterns, PrimPattern;

flowtype lexicalLocalUses {forward} on Expr;

propagate lexicalLocalUses
  on Expr, ExprInhs, ExprInh, Exprs, AppExprs, AppExpr, AnnoAppExprs, AnnoExpr,
     PrimPatterns, PrimPattern
  excluding lambdap, exprInh, noteAttachment, letp;

{-- The bindings of a let: each one's fName, and the lexicalLocalUses of its right-hand side. -}
monoid attribute lexicalLocalBindingUses :: [(String, [(String, Boolean)])];
attribute lexicalLocalBindingUses occurs on AssignExpr;
propagate lexicalLocalBindingUses on AssignExpr;

fun markUnsafeUses [(String, Boolean)] ::= us::[(String, Boolean)] =
  map(\ u::(String, Boolean) -> (fst(u), false), us);

aspect production lambdap
top::Expr ::= params::LambdaRHS e::Expr
{
  top.lexicalLocalUses := markUnsafeUses(e.lexicalLocalUses);
}

aspect production exprInh
top::ExprInh ::= lhs::ExprLHSExpr '=' e::Expr ';'
{
  top.lexicalLocalUses := markUnsafeUses(e.lexicalLocalUses);
}

aspect production noteAttachment
top::Expr ::= 'attachNote' note::Expr 'on' e::Expr 'end'
{
  top.lexicalLocalUses := markUnsafeUses(note.lexicalLocalUses) ++ e.lexicalLocalUses;
}

aspect production letp
top::Expr ::= la::AssignExpr  e::Expr
{
  -- A binding's right-hand side only runs if the binding is used, and the translation drops the
  -- bindings the body never uses, so only the used bindings' right-hand sides count.
  -- (A binding can't be used by its siblings: see la.env.)
  top.lexicalLocalUses :=
    e.lexicalLocalUses ++
    flatMap(
      \ b::(String, [(String, Boolean)]) ->
        if lookup(fst(b), e.lexicalLocalUses).isJust then snd(b) else [],
      la.lexicalLocalBindingUses);
}

aspect production assignExpr
top::AssignExpr ::= id::Name '::' t::TypeExpr '=' e::Expr
{
  top.lexicalLocalBindingUses <- [(fName, e.lexicalLocalUses)];
}

aspect production lexicalLocalReference
top::Expr ::= @q::QName  _ _ _
{
  top.lexicalLocalUses <- [(q.lookupValue.fullName, true)];
}
