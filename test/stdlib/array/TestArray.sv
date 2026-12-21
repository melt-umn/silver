
import silver:testing;
import silver:util:array as arr;
import stdlib;

global plus :: (Integer ::= Integer Integer) = \ x::Integer y::Integer -> x + y;

-- fromList, toList, tabulate, length

global a3 :: arr:Array<Integer> = arr:fromList([10, 20, 30]);
global squares :: arr:Array<Integer> = arr:tabulate(5, \ i::Integer -> i * i);

equalityTest ( arr:toList(a3), [10, 20, 30], [Integer], core_tests ) ;
equalityTest ( arr:toList(squares), [0, 1, 4, 9, 16], [Integer], core_tests ) ;
equalityTest ( length(a3), 3, Integer, core_tests ) ;
equalityTest ( length(squares), 5, Integer, core_tests ) ;
equalityTest ( arr:arrayLength(a3), 3, Integer, core_tests ) ;
equalityTest ( arr:toList(arr:fromList(["a", "b"])), ["a", "b"], [String], core_tests ) ;

-- index and lookup, at and beyond both bounds

equalityTest ( arr:index(0, a3), 10, Integer, core_tests ) ;
equalityTest ( arr:index(1, a3), 20, Integer, core_tests ) ;
equalityTest ( arr:index(2, a3), 30, Integer, core_tests ) ;
equalityTest ( arr:index(4, squares), 16, Integer, core_tests ) ;

equalityTest ( arr:lookup(0, a3), just(10), Maybe<Integer>, core_tests ) ;
equalityTest ( arr:lookup(2, a3), just(30), Maybe<Integer>, core_tests ) ;
equalityTest ( arr:lookup(3, a3), nothing(), Maybe<Integer>, core_tests ) ;
equalityTest ( arr:lookup(-1, a3), nothing(), Maybe<Integer>, core_tests ) ;

-- map, foldl, foldr

equalityTest ( arr:toList(arr:map(\ x::Integer -> x + 1, a3)), [11, 21, 31], [Integer], core_tests ) ;
equalityTest ( arr:toList(arr:map(toString, a3)), ["10", "20", "30"], [String], core_tests ) ;
equalityTest ( arr:foldl(plus, 0, a3), 60, Integer, core_tests ) ;
equalityTest ( arr:foldr(plus, 0, a3), 60, Integer, core_tests ) ;
-- Same association as the list folds
equalityTest ( arr:foldl(\ x::Integer y::Integer -> x - y, 1, a3), foldl(\ x::Integer y::Integer -> x - y, 1, [10, 20, 30]), Integer, core_tests ) ;
equalityTest ( arr:foldr(\ x::Integer y::Integer -> x - y, 1, a3), foldr(\ x::Integer y::Integer -> x - y, 1, [10, 20, 30]), Integer, core_tests ) ;
equalityTest ( arr:foldl(\ s::String x::Integer -> s ++ toString(x), "<", a3), "<102030", String, core_tests ) ;
equalityTest ( arr:foldr(\ x::Integer s::String -> toString(x) ++ s, ">", a3), "102030>", String, core_tests ) ;
equalityTest ( arr:foldr(\ x::Integer l::[Integer] -> x :: l, [], squares), [0, 1, 4, 9, 16], [Integer], core_tests ) ;

-- The empty array

global a0 :: arr:Array<Integer> = arr:empty();

equalityTest ( length(a0), 0, Integer, core_tests ) ;
equalityTest ( arr:toList(a0), [], [Integer], core_tests ) ;
equalityTest ( arr:toList(arr:fromList([])), [], [Integer], core_tests ) ;
equalityTest ( arr:toList(arr:tabulate(0, \ i::Integer -> i)), [], [Integer], core_tests ) ;
equalityTest ( arr:toList(arr:tabulate(-3, \ i::Integer -> i)), [], [Integer], core_tests ) ;
equalityTest ( arr:lookup(0, a0), nothing(), Maybe<Integer>, core_tests ) ;
equalityTest ( arr:toList(arr:map(\ x::Integer -> x + 1, a0)), [], [Integer], core_tests ) ;
equalityTest ( arr:foldl(plus, 7, a0), 7, Integer, core_tests ) ;
equalityTest ( arr:foldr(plus, 7, a0), 7, Integer, core_tests ) ;
equalityTest ( a0, mempty, arr:Array<Integer>, core_tests ) ;
equalityTest ( arr:toList(a0 ++ a0), [], [Integer], core_tests ) ;
equalityTest ( arr:toList(concat([])), [], [Integer], core_tests ) ;

-- Eq and Ord. The order is that of the lists of elements.

equalityTest ( a3, arr:fromList([10, 20, 30]), arr:Array<Integer>, core_tests ) ;
equalityTest ( a3 == arr:fromList([10, 20, 31]), false, Boolean, core_tests ) ;
equalityTest ( a3 == arr:fromList([10, 20]), false, Boolean, core_tests ) ;
equalityTest ( a3 != arr:fromList([10, 20]), true, Boolean, core_tests ) ;
equalityTest ( a3 == a0, false, Boolean, core_tests ) ;
equalityTest ( arr:eqBy(\ x::Integer y::Integer -> x % 10 == y % 10, a3, arr:fromList([0, 0, 0])), true, Boolean, core_tests ) ;
equalityTest ( arr:fromList([[1], [2, 3]]), arr:fromList([[1], [2, 3]]), arr:Array<[Integer]>, core_tests ) ;
equalityTest ( arr:fromList([a3, a0]), arr:fromList([a3, a0]), arr:Array<arr:Array<Integer>>, core_tests ) ;

global orderedLists :: [[Integer]] = [[], [10], [10, 20], [10, 20, 30], [10, 20, 31], [10, 21], [11]];
global listPairs :: [([Integer], [Integer])] =
  flatMap(\ l::[Integer] -> map(\ r::[Integer] -> (l, r), orderedLists), orderedLists);
fun sign Integer ::= x::Integer = if x < 0 then -1 else if x > 0 then 1 else 0;

equalityTest (
  map(\ p::([Integer], [Integer]) -> sign(compare(arr:fromList(p.1), arr:fromList(p.2))), listPairs),
  map(\ p::([Integer], [Integer]) -> sign(compare(p.1, p.2)), listPairs),
  [Integer], core_tests ) ;
equalityTest (
  map(\ p::([Integer], [Integer]) -> arr:fromList(p.1) <= arr:fromList(p.2), listPairs),
  map(\ p::([Integer], [Integer]) -> p.1 <= p.2, listPairs),
  [Boolean], core_tests ) ;
equalityTest ( a0 < a3, true, Boolean, core_tests ) ;
equalityTest ( a3 < arr:fromList([10, 21]), true, Boolean, core_tests ) ;
equalityTest ( a3 > arr:fromList([10, 20]), true, Boolean, core_tests ) ;
equalityTest ( arr:compareBy(\ x::Integer y::Integer -> y - x, a3, arr:fromList([10, 21])) > 0, true, Boolean, core_tests ) ;

-- Semigroup and Monoid

equalityTest ( arr:toList(a3 ++ squares), [10, 20, 30, 0, 1, 4, 9, 16], [Integer], core_tests ) ;
equalityTest ( arr:toList(a3 ++ a0), [10, 20, 30], [Integer], core_tests ) ;
equalityTest ( arr:toList(a0 ++ a3), [10, 20, 30], [Integer], core_tests ) ;
equalityTest ( arr:toList(concat([a3, a0, squares, a3])), [10, 20, 30, 0, 1, 4, 9, 16, 10, 20, 30], [Integer], core_tests ) ;
equalityTest ( arr:toList(arr:concatArrays([a3, a3])), [10, 20, 30, 10, 20, 30], [Integer], core_tests ) ;
equalityTest ( (a3 ++ squares) ++ a3, a3 ++ (squares ++ a3), arr:Array<Integer>, core_tests ) ;

-- Elements are not evaluated until they are demanded

global holes :: arr:Array<Integer> = arr:fromList([1, error("demanded element 1!!"), 3]);
global tabulatedHoles :: arr:Array<Integer> =
  arr:tabulate(3, \ i::Integer -> if i == 1 then error("demanded element 1!!") else i + 1);
global uncalledMap :: arr:Array<Integer> = arr:map(\ x::Integer -> error("called f!!"), holes);
global uncalledTabulate :: arr:Array<Integer> = arr:tabulate(3, \ i::Integer -> error("called f!!"));

equalityTest ( length(holes), 3, Integer, core_tests ) ;
equalityTest ( arr:index(0, holes), 1, Integer, core_tests ) ;
equalityTest ( arr:index(2, holes), 3, Integer, core_tests ) ;
equalityTest ( arr:index(0, tabulatedHoles), 1, Integer, core_tests ) ;
equalityTest ( arr:index(2, tabulatedHoles), 3, Integer, core_tests ) ;
equalityTest ( arr:lookup(1, holes).isJust, true, Boolean, core_tests ) ;
equalityTest ( length(arr:toList(holes)), 3, Integer, core_tests ) ;
equalityTest ( head(arr:toList(holes)), 1, Integer, core_tests ) ;
equalityTest ( arr:index(2, arr:fromList(arr:toList(holes))), 3, Integer, core_tests ) ;
equalityTest ( arr:index(2, arr:map(\ x::Integer -> x * 2, holes)), 6, Integer, core_tests ) ;
equalityTest ( length(uncalledMap), 3, Integer, core_tests ) ;
equalityTest ( length(uncalledTabulate), 3, Integer, core_tests ) ;
equalityTest ( length(holes ++ holes), 6, Integer, core_tests ) ;
equalityTest ( arr:index(5, holes ++ holes), 3, Integer, core_tests ) ;
equalityTest ( arr:index(3, concat([holes, holes])), 1, Integer, core_tests ) ;
-- Folds only evaluate what the operator demands
equalityTest ( arr:foldl(\ n::Integer x::Integer -> n + 1, 0, holes), 3, Integer, core_tests ) ;
equalityTest ( arr:foldr(\ x::Integer n::Integer -> n + 1, 0, holes), 3, Integer, core_tests ) ;
equalityTest ( arr:foldl(\ x::Integer y::Integer -> y, error("demanded i!!"), a3), 30, Integer, core_tests ) ;
equalityTest ( arr:foldr(\ x::Integer y::Integer -> x, error("demanded i!!"), a3), 10, Integer, core_tests ) ;
-- Comparisons stop at the first difference
equalityTest ( holes == arr:fromList([2, 2, 3]), false, Boolean, core_tests ) ;
equalityTest ( holes == arr:fromList([1, 2]), false, Boolean, core_tests ) ;
equalityTest ( holes < arr:fromList([2, 2, 3]), true, Boolean, core_tests ) ;

-- An element is evaluated at most once

global stamps :: arr:Array<Integer> = arr:tabulate(4, \ i::Integer -> genInt());

equalityTest ( arr:index(2, stamps), arr:index(2, stamps), Integer, core_tests ) ;
equalityTest ( arr:toList(stamps), arr:toList(stamps), [Integer], core_tests ) ;
equalityTest ( arr:toList(arr:fromList(arr:toList(stamps))), arr:toList(stamps), [Integer], core_tests ) ;
equalityTest ( arr:toList(stamps ++ stamps), arr:toList(stamps) ++ arr:toList(stamps), [Integer], core_tests ) ;
equalityTest ( length(nub(arr:toList(stamps))), 4, Integer, core_tests ) ;

@{--
 - Counts the calls made to the function given to tabulate (or to map, if
 - 'mapped') when every element of an array of length 'n' is demanded twice.
 - Each call to genInt returns one more than the previous call did.
 -}
function countCalls
Integer ::= n::Integer  mapped::Boolean
{
  local a :: arr:Array<Integer> =
    if mapped
    then arr:map(\ x::Integer -> genInt(), arr:tabulate(n, \ i::Integer -> i))
    else arr:tabulate(n, \ i::Integer -> genInt());
  local before :: Integer = genInt();
  local first :: Integer = arr:foldl(plus, 0, a);
  local second :: Integer = arr:foldl(plus, 0, a);
  local after :: Integer = genInt();

  -- The condition evaluates 'before', 'first' and 'second' in that order, and then 'after' is evaluated.
  return if before >= 0 && first == second then after - before - 1 else -1;
}

equalityTest ( countCalls(1000, false), 1000, Integer, core_tests ) ;
equalityTest ( countCalls(1000, true), 1000, Integer, core_tests ) ;
equalityTest ( countCalls(0, false), 0, Integer, core_tests ) ;

-- An element may depend on other elements of the same array

global fibs :: arr:Array<Integer> =
  arr:tabulate(31, \ i::Integer -> if i < 2 then i else arr:index(i - 1, fibs) + arr:index(i - 2, fibs));

equalityTest ( arr:index(30, fibs), 832040, Integer, core_tests ) ;
equalityTest ( take(8, arr:toList(fibs)), [0, 1, 1, 2, 3, 5, 8, 13], [Integer], core_tests ) ;

-- 1,000,000 elements. The test suite is run with -Xss6M.

global million :: Integer = 1000000;
global big :: arr:Array<Integer> = arr:tabulate(million, \ i::Integer -> i % 10);
global bigList :: [Integer] = arr:toList(big);

equalityTest ( length(big), million, Integer, core_tests ) ;
equalityTest ( arr:foldl(plus, 0, big), 4500000, Integer, core_tests ) ;
equalityTest ( arr:foldr(plus, 0, big), 4500000, Integer, core_tests ) ;
equalityTest ( arr:index(999999, big), 9, Integer, core_tests ) ;
equalityTest ( arr:foldl(plus, 0, arr:map(\ x::Integer -> x + 1, big)), 5500000, Integer, core_tests ) ;
equalityTest ( length(bigList), million, Integer, core_tests ) ;
equalityTest ( arr:foldl(plus, 0, arr:fromList(bigList)), 4500000, Integer, core_tests ) ;
equalityTest ( big == arr:fromList(bigList), true, Boolean, core_tests ) ;
equalityTest ( compare(big, arr:map(\ x::Integer -> x, big)), 0, Integer, core_tests ) ;
equalityTest ( arr:foldl(plus, 0, big ++ big), 9000000, Integer, core_tests ) ;

@{--
 - An array in which each element but the first depends on the one before it.
 -}
function runningTotals
arr:Array<Integer> ::= n::Integer
{
  local totals :: arr:Array<Integer> =
    arr:tabulate(n, \ i::Integer -> if i == 0 then 0 else arr:index(i - 1, totals) + i % 10);
  return totals;
}

-- foldl demands the elements in index order, so no evaluation is nested more than one deep.
equalityTest ( arr:foldl(\ x::Integer y::Integer -> y, 0, runningTotals(million)), 4500000, Integer, core_tests ) ;

-- Elements that are trees, and references to decorated trees

inherited attribute offset :: Integer;
synthesized attribute total :: Integer;
synthesized attribute stamp :: Integer;

nonterminal Cell with offset, total, stamp;

abstract production cell
top::Cell ::= n::Integer
{
  top.total = n + top.offset;
  top.stamp = genInt();
}

global cells :: arr:Array<Cell> = arr:tabulate(3, cell);
global cellRefs :: arr:Array<Decorated Cell with {offset}> =
  arr:map(\ c::Cell -> decorate c with {offset = 100;}, cells);

equalityTest ( decorate arr:index(1, cells) with {offset = 10;}.total, 11, Integer, core_tests ) ;
equalityTest ( arr:index(2, cellRefs).total, 102, Integer, core_tests ) ;
equalityTest ( arr:foldl(\ x::Integer c::Decorated Cell with {offset} -> x + c.total, 0, cellRefs), 303, Integer, core_tests ) ;
-- Indexing returns the same decorated tree each time
equalityTest ( arr:index(2, cellRefs).stamp, arr:index(2, cellRefs).stamp, Integer, core_tests ) ;

-- Trees built by the function given to tabulate or map get their origin from
-- the production that called it, as they do with map on a list.

tracked nonterminal Item with tabulated, mapped, mappedList;
synthesized attribute tabulated :: arr:Array<Item>;
synthesized attribute mapped :: arr:Array<Item>;
synthesized attribute mappedList :: [Item];

abstract production item
top::Item ::= n::Integer
{
  top.tabulated = arr:tabulate(2, \ i::Integer -> item(n + i));
  top.mapped = arr:map(item, arr:fromList([n, n + 1]));
  top.mappedList = map(item, [n, n + 1]);
}

fun originKind String ::= x::a =
  case getOriginInfo(x) of
  | just(originOriginInfo(_, _, originType=setAtConstructionOIT())) -> "construction"
  | just(otherOriginInfo(_, originType=setFromFFIOIT())) -> "ffi"
  | _ -> "other"
  end;

equalityTest ( originKind(head(tail(item(5).mappedList))), "construction", String, core_tests ) ;
equalityTest ( originKind(arr:index(1, item(5).tabulated)), "construction", String, core_tests ) ;
equalityTest ( originKind(arr:index(1, item(5).mapped)), "construction", String, core_tests ) ;
