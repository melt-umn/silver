grammar silver_features;

-- Tests for local strictness in the Java translation (LocalStrictness.sv in
-- silver:compiler:modification:let_fix:java): it drops the thunks of unused lets and pattern
-- variables, inlines lets that are used once, and declares the locals of a let in return
-- position before the return, rather than in a closure.
-- The functions take a dummy argument, so each test evaluates them anew.

-- Inlining doesn't change when a let is evaluated: y's genInt() still runs before x's, since
-- Java evaluates the left operand of `-` first.
function lsOrder
Integer ::= dummy::Integer
{
  return let x::Integer = genInt() in let y::Integer = genInt() in y - x end end;
}
equalityTest(lsOrder(0), -1, Integer, silver_tests);

-- A lambda body may run many times, so a let it uses isn't inlined into it.
function lsLambda
Boolean ::= dummy::Integer
{
  return let x::Integer = genInt() in let f::(Integer ::= Integer) = \ i::Integer -> x + i in f(0) == f(0) end end;
}
equalityTest(lsLambda(0), true, Boolean, silver_tests);

function lsLambdaMap
Boolean ::= dummy::Integer
{
  return let x::Integer = genInt() in let l::[Integer] = map(\ i::Integer -> x + i, [0, 0]) in head(l) == last(l) end end;
}
equalityTest(lsLambdaMap(0), true, Boolean, silver_tests);

-- An unused let is never evaluated, and nor is one used once lazily.
function lsLazy
Integer ::= dummy::Integer
{
  return let x::Integer = error("x") in let y::Integer = error("y") in fst((5, y)) end end;
}
equalityTest(lsLazy(0), 5, Integer, silver_tests);

fun lsIgnoreInt Integer ::= dummy::Integer = 7;

-- A let in a lazy position stays lazy, even when it no longer needs a closure.
function lsLazyLet
Integer ::= dummy::Integer
{
  return lsIgnoreInt(let x::Integer = error("x") in x end);
}
equalityTest(lsLazyLet(0), 7, Integer, silver_tests);

nonterminal LSNode with lsSyn;
synthesized attribute lsSyn :: Integer;
abstract production lsNode
top::LSNode ::=
{
  top.lsSyn = 1;
}

fun lsIgnoreNode Integer ::= dummy::LSNode = 7;

-- Undecorating a decorated local used once lazily doesn't evaluate it.
function lsLazyUndecorate
Integer ::= dummy::Integer
{
  return let d::Decorated LSNode = error("d") in lsIgnoreNode(^d) end;
}
equalityTest(lsLazyUndecorate(0), 7, Integer, silver_tests);

-- Pattern variables refer to their own match's scrutinee, even inside a nested match, so h
-- (used once) isn't inlined into the inner match.
function lsNestedCons
Integer ::= l::[Integer]
{
  return case l of h :: t -> case t of h2 :: _ -> h + h2 | [] -> 10 end | [] -> 0 end;
}
equalityTest(lsNestedCons([1, 2, 3]), 3, Integer, silver_tests);
equalityTest(lsNestedCons([4]), 10, Integer, silver_tests);
equalityTest(lsNestedCons([]), 0, Integer, silver_tests);

nonterminal LSPair with lsSyn;
abstract production lsPair
top::LSPair ::= a::Integer  b::LSNode
{
  top.lsSyn = b.lsSyn;
}

-- An unused pattern variable is never evaluated.
function lsUnusedPatternVar
Integer ::= dummy::Integer
{
  return
    (case lsPair(error("a"), lsNode()) of lsPair(a, b) -> b.lsSyn end) +
    (case lsPair(2, error("b")) of lsPair(a, b) -> a end);
}
equalityTest(lsUnusedPatternVar(0), 3, Integer, silver_tests);

-- The same with a primitive match, which binds the pattern variables directly (a case binds
-- each one again with a let, which local strictness drops when it's unused).
function lsUnusedPrimitivePatternVar
Integer ::= dummy::Integer
{
  return
    (match lsPair(error("a"), error("b")) return Integer with lsPair(a, b) -> 1 else -> 0 end) +
    (match lsPair(2, error("b")) return Integer with lsPair(a, b) -> a else -> 0 end);
}
equalityTest(lsUnusedPrimitivePatternVar(0), 3, Integer, silver_tests);

-- x's use in a binding that's never used doesn't count, so x is used once (and inlined), and is
-- still evaluated after y.
function lsUseInUnusedBinding
Integer ::= dummy::Integer
{
  return
    let x::Integer = genInt() in
      let unused::Integer = x + error("unused") in
        let y::Integer = genInt() in y - x end
      end
    end;
}
equalityTest(lsUseInUnusedBinding(0), -1, Integer, silver_tests);

-- Inlining a polymorphic let, and primitive values (which Java boxes), compiles and gives the
-- right values. (An inlined strict use is cast to the local's Java type, so it has the type of
-- `x.eval()`; today's templates cast every such use again, so these don't depend on that cast.)
fun lsId a ::= x::a = let y::a = x in y end;
equalityTest(lsId(3), 3, Integer, silver_tests);
equalityTest(lsId("abc"), "abc", String, silver_tests);

function lsInteger
Boolean ::= dummy::Integer
{
  return let i::Integer = 5 in i == 5 end;
}
equalityTest(lsInteger(0), true, Boolean, silver_tests);

function lsBoolean
Boolean ::= dummy::Integer
{
  return let b::Boolean = 1 < 2 in b == true end;
}
equalityTest(lsBoolean(0), true, Boolean, silver_tests);

function lsFloat
Boolean ::= dummy::Integer
{
  return let f::Float = 1.5 in f == 1.5 end;
}
equalityTest(lsFloat(0), true, Boolean, silver_tests);

-- An inlined local's Java is parenthesized, so `!` applies to all of it.
function lsNotComparison
Boolean ::= dummy::Integer
{
  return let b::Boolean = "a" < "b" in !b end;
}
equalityTest(lsNotComparison(0), false, Boolean, silver_tests);

-- A GADT pattern's arm refines the result type. (For the same with a case, see
-- local_strictness_gadt/.)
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
    match e return a with
      lsIntExpr(i) -> let j::Integer = i + 1 in j * j end
    | lsBoolExpr(b) -> let c::Boolean = !b in c && c end
    else -> error("lsEvalExpr")
    end;
}
equalityTest(lsEvalExpr(lsIntExpr(2)), 9, Integer, silver_tests);
equalityTest(lsEvalExpr(lsBoolExpr(false)), true, Boolean, silver_tests);

-- Lets in return position, whose locals are declared before the return. Each of these lets
-- uses its local twice, so it isn't inlined.
function lsReturnFunction
Integer ::= n::Integer
{
  return let x::Integer = n + 1 in x * x end;
}
equalityTest(lsReturnFunction(2), 9, Integer, silver_tests);

fun lsReturnConcise Integer ::= n::Integer = let x::Integer = n + 1 in x * x end;
equalityTest(lsReturnConcise(2), 9, Integer, silver_tests);

function lsReturnLambda
Integer ::= n::Integer
{
  return (\ m::Integer -> let x::Integer = m + 1 in x * x end)(n);
}
equalityTest(lsReturnLambda(2), 9, Integer, silver_tests);

function lsReturnArm
Integer ::= m::Maybe<Integer>
{
  return
    case m of
    | just(n) -> let x::Integer = n + 1 in x * x end
    | nothing() -> let y::Integer = 2 in y + y end
    end;
}
equalityTest(lsReturnArm(just(2)), 9, Integer, silver_tests);
equalityTest(lsReturnArm(nothing()), 4, Integer, silver_tests);

function lsReturnPrimitiveArms
Integer ::= i::Integer  f::Float  s::String  b::Boolean  l::[Integer]
{
  return
    (case i of 1 -> let x::Integer = i + 2 in x * x end | _ -> 0 end) +
    (case f of 1.5 -> let x::Integer = 4 in x * x end | _ -> 0 end) +
    (case s of "a" -> let x::Integer = 5 in x * x end | _ -> 0 end) +
    (case b of true -> let x::Integer = 6 in x * x end | false -> 0 end) +
    (case l of [] -> let x::Integer = 7 in x * x end | h :: _ -> let x::Integer = h in x * x end end);
}
equalityTest(lsReturnPrimitiveArms(1, 1.5, "a", true, []), 9 + 16 + 25 + 36 + 49, Integer, silver_tests);
equalityTest(lsReturnPrimitiveArms(0, 0.0, "", false, [8]), 64, Integer, silver_tests);

function lsReturnFailure
Integer ::= m::Maybe<Integer>
{
  return
    match m return Integer with
      just(n) -> n
    else -> let x::Integer = 3 in x * x end
    end;
}
equalityTest(lsReturnFailure(nothing()), 9, Integer, silver_tests);
equalityTest(lsReturnFailure(just(1)), 1, Integer, silver_tests);

synthesized attribute lsReturned :: Integer occurs on LSPair;
aspect production lsPair
top::LSPair ::= a::Integer  b::LSNode
{
  top.lsReturned = let x::Integer = a + 1 in x * x end;
}
equalityTest(decorate lsPair(2, lsNode()) with {}.lsReturned, 9, Integer, silver_tests);

nonterminal LSInhNode with lsInh, lsSyn;
inherited attribute lsInh :: Integer;
abstract production lsInhNode
top::LSInhNode ::=
{
  top.lsSyn = top.lsInh;
}

function lsReturnInh
Integer ::= n::Integer
{
  return decorate lsInhNode() with { lsInh = let x::Integer = n + 1 in x * x end; }.lsSyn;
}
equalityTest(lsReturnInh(2), 9, Integer, silver_tests);

function lsReturnNested
Integer ::= n::Integer
{
  return
    let a::Integer = n + 1 in
      let b::Integer = a * a in
        let c::Integer = b + a in
          c * c + b
        end
      end
    end;
}
equalityTest(lsReturnNested(2), 153, Integer, silver_tests);

-- A case binds its scrutinee (__match_expr), and what it does if an arm doesn't match
-- (__match_fail: here, try the next arm), with lets that are each used once here. They're inlined
-- even into a case whose Java is long, if the method they go in isn't: most of this case's Java
-- is in the thunks of the list's elements, which are methods of their own (see
-- localInlineMaxChars). The next arm still only runs if the first doesn't match.
function lsBigCase
[Integer] ::= m::Maybe<Integer>  y::Integer
{
  return
    case m of
    | just(1) -> [y]
    | just(x) ->
        [x] ++ [x + 1] ++ [x + 2] ++ [x + 3] ++ [x + 4] ++ [x + 5] ++ [x + 6] ++ [x + 7]
        ++ [x + 8] ++ [x + 9] ++ [x + 10] ++ [x + 11] ++ [x + 12] ++ [x + 13] ++ [x + 14]
        ++ [x + 15] ++ [x + 16] ++ [x + 17] ++ [x + 18] ++ [x + 19] ++ [x + 20] ++ [x + 21]
        ++ [x + 22] ++ [x + 23] ++ [x + 24] ++ [x + 25] ++ [x + 26] ++ [x + 27] ++ [x + 28]
        ++ [x + 29] ++ [x + 30] ++ [x + 31] ++ [x + 32] ++ [x + 33] ++ [x + 34] ++ [x + 35]
        ++ [x + 36] ++ [x + 37] ++ [x + 38] ++ [x + 39] ++ [x + 40] ++ [x + 41] ++ [x + 42]
        ++ [x + 43] ++ [x + 44] ++ [x + 45] ++ [x + 46] ++ [x + 47] ++ [x + 48] ++ [x + 49]
        ++ [x + 50] ++ [x + 51] ++ [x + 52] ++ [x + 53] ++ [x + 54] ++ [x + 55] ++ [x + 56]
        ++ [x + 57] ++ [x + 58] ++ [x + 59]
    | nothing() -> []
    end;
}
equalityTest(lsBigCase(just(1), 7), [7], [Integer], silver_tests);
equalityTest(lsBigCase(just(2), 0), range(2, 62), [Integer], silver_tests);
equalityTest(lsBigCase(nothing(), 0), [], [Integer], silver_tests);

-- A let that isn't in return position, and has nothing left to declare once its local is
-- inlined, only goes in place if it's small; if not (like the second one here), it keeps its
-- closure (see localInPlaceMaxChars). Either way, it runs at the same point: the left operand of
-- `-` first.
function lsInPlaceOrder
Integer ::= dummy::Integer
{
  return
    (let x::Integer = genInt() in x end) -
    (let y::Integer = genInt() in
       y + dummy + dummy + dummy + dummy + dummy + dummy + dummy + dummy
         + dummy + dummy + dummy + dummy + dummy + dummy + dummy + dummy
         + dummy + dummy + dummy + dummy + dummy + dummy + dummy + dummy
     end);
}
equalityTest(lsInPlaceOrder(0), -1, Integer, silver_tests);
