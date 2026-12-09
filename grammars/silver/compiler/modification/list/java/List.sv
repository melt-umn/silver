grammar silver:compiler:modification:list:java;

import silver:compiler:modification:list;
import silver:compiler:definition:core;
import silver:compiler:translation:java:core;

-- A wonderous hack
aspect production emptyList
top::Expr ::= '[' ']'
{
  -- Technically, this is interfering, however it's hardly the worst violation
  -- in the Silver compiler, and it's not too bad: we do the same thing, just
  -- slightly more efficiently.
  -- For the time being, this is easier than (and as effective as) amending
  -- function calls with special optimization cases.

  -- This makes `[]` act like a constant literal (e.g. a number) instead of
  -- a function call.
  top.translation = "(common.ConsCell)common.ConsCell.nil";
  top.lazyTranslation = top.translation;
}

{--
 - The lazy translations of the elements that a chain of `::` (such as a list
 - literal) puts in front of a list, first to last. Empty for an expression that
 - is not such a chain and does not forward to one.
 -}
synthesized attribute consElemTranslations :: [String] occurs on Expr;
{--
 - The lazy translation of the list that follows `consElemTranslations`.
 -}
synthesized attribute consTailTranslation :: String occurs on Expr;

aspect default production
top::Expr ::=
{
  top.consElemTranslations = [];
  top.consTailTranslation = top.lazyTranslation;
}

aspect production consListOp
top::Expr ::= h::Expr '::' t::Expr
{
  top.consElemTranslations = h.lazyTranslation :: t.consElemTranslations;
  -- When t is not a chain itself, ask for its lazyTranslation here: a production
  -- that forwards may define one that differs from its forward's. A t that forwards
  -- to a chain counts as a chain, and a lazyTranslation of its own is not used.
  top.consTailTranslation =
    if null(t.consElemTranslations) then t.lazyTranslation else t.consTailTranslation;

  -- Also avoid an extra function call for `::` (remember, this is used in list literals)
  top.translation =
    if null(t.consElemTranslations)
    then s"new common.ConsCell(${h.lazyTranslation}, ${t.lazyTranslation})"
    -- Nested constructor calls would make the depth of the Java expression, and
    -- with it the stack that javac needs, grow with the length of the chain.
    else s"common.ConsCell.cons(new Object[]{${implode(", ", top.consElemTranslations)}}, ${top.consTailTranslation})";

  -- Avoid wrapping the ConsCell constructor in an extra thunk.
  -- This is analagous to the trick with invokeLazyTranslation on productionReference.
  top.lazyTranslation = top.translation;
}
