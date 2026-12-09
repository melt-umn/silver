grammar performance;

nonterminal Q;

synthesized attribute a_q :: Q occurs on Q;
synthesized attribute str :: String occurs on Q;

abstract production q1
top::Q ::= bot::Q
{
  top.a_q = ^bot;
  top.str = "q";
}

-- loop!
global q :: Q = q1(q);

equalityTest ( q.str, "q", String, performance_tests ) ;
equalityTest ( q.a_q.str, "q", String, performance_tests ) ;
equalityTest ( q.a_q.a_q.str, "q", String, performance_tests ) ;
equalityTest ( q.a_q.a_q.a_q.str, "q", String, performance_tests ) ;

-- loop with lists!
global infiniteOnes :: [Integer] = 1 :: infiniteOnes;

equalityTest ( take(5,infiniteOnes), [1,1,1,1,1], [Integer], performance_tests ) ;

-- a lot of tests, to ensure list operations are sufficiently lazy
equalityTest ( head(1 :: error("demanded tail!!")), 1, Integer, performance_tests ) ;
equalityTest ( head([1] ++ error("demanded tail!!")), 1, Integer, performance_tests ) ;
equalityTest ( null([1] ++ error("demanded tail!!")), false, Boolean, performance_tests ) ;
equalityTest ( tail([error("demanded head!!")]), [], [Integer], performance_tests ) ;
equalityTest ( head((1 :: error("demaned tail1")) ++ error("demanded tail2")), 1, Integer, performance_tests ) ;
equalityTest ( head((1 :: error("demaned tail1")) ++ error("demanded tail2") ++ 2 :: error("demanded tail3")), 1, Integer, performance_tests ) ;
equalityTest ( head(((1 :: error("demaned tail1")) ++ error("demanded tail2")) ++ 2 :: error("demanded tail3")), 1, Integer, performance_tests ) ;

global nolist :: [Integer] = error ("oops!");

equalityTest ( null(head(nolist) :: tail(nolist)), false, Boolean, performance_tests ) ;


-- The list functions that are loops in the runtime (filter, containsBy, nubBy,
-- uniqBy, removeBy, removeAllBy, last, drop, dropWhile, positionOfHelper,
-- reverseHelp) must demand no more of their arguments than their definitions in
-- List.sv do, and those that produce a list must still produce it incrementally.
-- foldlStrict is a loop as well.  It evaluates each application of its operator,
-- but must not itself demand an element or the initial value.  foldl is not a
-- loop, and must not evaluate an application that its result does not need.

fun natsFrom [Integer] ::= n::Integer = n :: natsFrom(n + 1);
fun isEven Boolean ::= i::Integer = i % 2 == 0;
fun neverEq Boolean ::= x::Integer y::Integer = false;

global noIntegers :: [Integer] = [];

-- foldlStrict: elements are passed on unevaluated, as is the initial value
equalityTest ( foldlStrict(\ n::Integer x::Integer -> n + 1, 0, [error("demanded element!!"), error("demanded element!!")]), 2, Integer, performance_tests ) ;
equalityTest ( foldlStrict(\ a::Integer x::Integer -> x, error("demanded initial value!!"), [1, 2]), 2, Integer, performance_tests ) ;
-- foldlStrict: what the operator leaves unevaluated inside its result stays unevaluated,
-- and the operator is not demanded for an empty list
equalityTest ( foldlStrict(\ p::(Integer, Integer) x::Integer -> (p.1 + x, error("demanded component!!")), (0, 0), [1, 2]).1, 3, Integer, performance_tests ) ;
equalityTest ( foldlStrict(error("demanded function!!"), 7, noIntegers), 7, Integer, performance_tests ) ;

-- foldl: an application that the result does not need is not evaluated, whether
-- the application that follows discards it or keeps it as the tail of its result
-- (foldlStrict evaluates both, and raises their errors: test/stdlib/list_errors)
equalityTest ( foldl(\ a::Integer x::Integer -> if x > 1 then x else a, error("demanded application!!"), [1, 2]), 2, Integer, performance_tests ) ;
equalityTest ( head(foldl(\ acc::[Integer] x::Integer -> if x == 0 then error("demanded application!!") else x :: acc, [], [0, 1])), 1, Integer, performance_tests ) ;
-- foldl1 is foldl over the tail, so the same holds for it
equalityTest ( foldl1(\ a::Integer x::Integer -> if x > 1 then x else a, [error("demanded application!!"), 1, 2]), 2, Integer, performance_tests ) ;

-- filter
equalityTest ( head(filter(isEven, 1 :: 2 :: error("demanded tail!!"))), 2, Integer, performance_tests ) ;
equalityTest ( take(3, filter(isEven, natsFrom(0))), [0, 2, 4], [Integer], performance_tests ) ;
equalityTest ( length(filter(\ x::Integer -> true, [error("demanded element!!"), error("demanded element!!")])), 2, Integer, performance_tests ) ;
equalityTest ( null(filter(error("demanded function!!"), noIntegers)), true, Boolean, performance_tests ) ;

-- containsBy
equalityTest ( contains(2, 1 :: 2 :: error("demanded tail!!")), true, Boolean, performance_tests ) ;
equalityTest ( containsBy(neverEq, 0, [error("demanded element!!")]), false, Boolean, performance_tests ) ;
equalityTest ( containsBy(error("demanded function!!"), 0, noIntegers), false, Boolean, performance_tests ) ;
equalityTest ( containsBy(neverEq, error("demanded element!!"), [1]), false, Boolean, performance_tests ) ;

-- nubBy
equalityTest ( head(nub(1 :: error("demanded tail!!"))), 1, Integer, performance_tests ) ;
equalityTest ( head(tail(nub(1 :: 1 :: 2 :: error("demanded tail!!")))), 2, Integer, performance_tests ) ;
equalityTest ( head(tail(nub([1, 2, error("demanded element!!")]))), 2, Integer, performance_tests ) ;
equalityTest ( take(3, nub(natsFrom(0))), [0, 1, 2], [Integer], performance_tests ) ;
equalityTest ( length(nubBy(neverEq, [error("demanded element!!")])), 1, Integer, performance_tests ) ;
equalityTest ( null(tail(nubBy(neverEq, [error("demanded element!!"), error("demanded element!!")]))), false, Boolean, performance_tests ) ;
equalityTest ( null(nubBy(error("demanded function!!"), noIntegers)), true, Boolean, performance_tests ) ;
equalityTest ( null(tail(nubBy(error("demanded function!!"), [1]))), true, Boolean, performance_tests ) ;

-- uniqBy
equalityTest ( head(uniq(1 :: 1 :: 2 :: error("demanded tail!!"))), 1, Integer, performance_tests ) ;
equalityTest ( take(3, uniq(natsFrom(0))), [0, 1, 2], [Integer], performance_tests ) ;
equalityTest ( length(uniqBy(neverEq, [error("demanded element!!"), error("demanded element!!")])), 2, Integer, performance_tests ) ;
equalityTest ( null(uniqBy(error("demanded function!!"), [1])), false, Boolean, performance_tests ) ;

-- removeBy
equalityTest ( head(remove(0, 0 :: 1 :: error("demanded tail!!"))), 1, Integer, performance_tests ) ;
equalityTest ( take(2, remove(1, natsFrom(0))), [0, 2], [Integer], performance_tests ) ;
equalityTest ( null(removeBy(neverEq, 0, [error("demanded element!!")])), false, Boolean, performance_tests ) ;
equalityTest ( null(removeBy(error("demanded function!!"), 0, noIntegers)), true, Boolean, performance_tests ) ;
equalityTest ( null(removeBy(neverEq, error("demanded element!!"), [1])), false, Boolean, performance_tests ) ;

-- removeAllBy
equalityTest ( head(removeAll([0, 2], 0 :: 1 :: error("demanded tail!!"))), 1, Integer, performance_tests ) ;
equalityTest ( take(2, removeAll([1, 2], natsFrom(0))), [0, 3], [Integer], performance_tests ) ;
equalityTest ( null(removeAllBy(neverEq, [error("demanded element!!")], [error("demanded element!!")])), false, Boolean, performance_tests ) ;
equalityTest ( null(removeAllBy(error("demanded function!!"), noIntegers, [1])), false, Boolean, performance_tests ) ;
equalityTest ( null(removeAllBy(error("demanded function!!"), [1], noIntegers)), true, Boolean, performance_tests ) ;

-- last
equalityTest ( last([error("demanded element!!"), 2]), 2, Integer, performance_tests ) ;

-- drop
equalityTest ( head(drop(2, 1 :: 2 :: 3 :: error("demanded tail!!"))), 3, Integer, performance_tests ) ;
equalityTest ( drop(1, [error("demanded element!!"), 2]), [2], [Integer], performance_tests ) ;
equalityTest ( null(drop(error("demanded number!!"), noIntegers)), true, Boolean, performance_tests ) ;

-- dropWhile
equalityTest ( head(dropWhile(isEven, 0 :: 1 :: error("demanded tail!!"))), 1, Integer, performance_tests ) ;
equalityTest ( null(dropWhile(\ x::Integer -> false, [error("demanded element!!")])), false, Boolean, performance_tests ) ;
equalityTest ( null(dropWhile(error("demanded function!!"), noIntegers)), true, Boolean, performance_tests ) ;

-- positionOfHelper
equalityTest ( positionOf(2, 1 :: 2 :: error("demanded tail!!")), 1, Integer, performance_tests ) ;
equalityTest ( positionOfHelper(eq, 5, [1, 2], error("demanded position!!")), -1, Integer, performance_tests ) ;
equalityTest ( positionOfBy(\ x::Integer y::Integer -> x > 1, 2, [error("demanded element!!")]), 0, Integer, performance_tests ) ;
equalityTest ( positionOfHelper(error("demanded function!!"), 0, noIntegers, 0), -1, Integer, performance_tests ) ;
equalityTest ( positionOfHelper(\ x::Integer y::Integer -> true, error("demanded element!!"), [1], 3), 3, Integer, performance_tests ) ;

-- reverseHelp
equalityTest ( head(reverse([error("demanded element!!"), 2])), 2, Integer, performance_tests ) ;
equalityTest ( head(reverseHelp([1, 2], error("demanded list!!"))), 2, Integer, performance_tests ) ;

-- unionBy and intersectBy are defined by filter and containsBy
equalityTest ( head(union(1 :: error("demanded tail!!"), [2])), 1, Integer, performance_tests ) ;
equalityTest ( head(intersect(1 :: error("demanded tail!!"), [1])), 1, Integer, performance_tests ) ;
equalityTest ( head(tail(intersect(natsFrom(0), [5, 7]))), 7, Integer, performance_tests ) ;

-- on an append cell that has not been evaluated, the first element stays unevaluated too
-- (only for functions that can stop there: the tail of an append cell evaluates its first element)
equalityTest ( null(filter(\ x::Integer -> true, [error("demanded element!!")] ++ [2])), false, Boolean, performance_tests ) ;
equalityTest ( containsBy(\ x::Integer y::Integer -> true, 0, [error("demanded element!!")] ++ [2]), true, Boolean, performance_tests ) ;
equalityTest ( positionOfHelper(\ x::Integer y::Integer -> true, 0, [error("demanded element!!")] ++ [2], 5), 5, Integer, performance_tests ) ;
equalityTest ( null(dropWhile(\ x::Integer -> false, [error("demanded element!!")] ++ [2])), false, Boolean, performance_tests ) ;
equalityTest ( null(nubBy(neverEq, [error("demanded element!!")] ++ [2])), false, Boolean, performance_tests ) ;
equalityTest ( null(removeBy(neverEq, 0, [error("demanded element!!")] ++ [2])), false, Boolean, performance_tests ) ;
equalityTest ( null(removeAllBy(neverEq, [1], [error("demanded element!!")] ++ [2])), false, Boolean, performance_tests ) ;

-- Going through the result of removeBy, nubBy, removeAllBy or intersectBy does
-- not evaluate the elements that were kept.  The loops in the runtime give
-- that, as does the definition of intersectBy with filter; the definitions of
-- the other three in List.sv, which are not run, do not.
equalityTest ( null(tail(removeBy(neverEq, 0, [error("demanded element!!"), 2]))), false, Boolean, performance_tests ) ;
equalityTest ( null(tail(tail(nubBy(neverEq, [1, error("demanded element!!"), 3])))), false, Boolean, performance_tests ) ;
equalityTest ( null(tail(removeAllBy(neverEq, [0], [error("demanded element!!"), 2]))), false, Boolean, performance_tests ) ;
equalityTest ( null(tail(intersectBy(\ x::Integer y::Integer -> true, [error("demanded element!!"), 2], [0]))), false, Boolean, performance_tests ) ;
