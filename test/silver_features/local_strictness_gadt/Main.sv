grammar local_strictness_gadt;

-- A let in the arm of a case on a GADT, whose arm refines the result type.
-- This is a grammar of its own, built apart from silver_features, since whether its Java compiles
-- depends on local strictness (LocalStrictness.sv in silver:compiler:modification:let_fix:java):
-- the case compiler binds a __match_fail local in each arm, of the arm's refined type, to the
-- outer __match_fail, whose Java type is Object, with no cast, which javac rejects. Nothing uses
-- that local, so local strictness drops it. So if this stops compiling, that older bug is back.

imports silver:testing;

mainTestSuite local_strictness_gadt_tests;

nonterminal LSExpr<a>;
abstract production lsIntExpr
top::LSExpr<Integer> ::= i::Integer
{}
abstract production lsBoolExpr
top::LSExpr<Boolean> ::= b::Boolean
{}

function lsEvalExpr
a ::= e::LSExpr<a>
{
  return
    case e of
    | lsIntExpr(i) -> let j::Integer = i + 1 in j * j end
    | lsBoolExpr(b) -> let c::Boolean = !b in c && c end
    end;
}
equalityTest(lsEvalExpr(lsIntExpr(2)), 9, Integer, local_strictness_gadt_tests);
equalityTest(lsEvalExpr(lsBoolExpr(false)), true, Boolean, local_strictness_gadt_tests);
