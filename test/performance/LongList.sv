grammar performance;

-- The list functions that are loops in the runtime must not need stack in
-- proportion to the length of the list.  A test suite is run with a 6M stack,
-- which is not enough for a stack frame for every element of this list.
-- foldl and foldl1 are not among them and are not run here: they suspend every
-- application of their operator, which needs stack for every element.
--
-- Where a list of k elements is expected, the first k + 1 elements of the result
-- are compared: that is the same test, and a failure does not print a long list.

global longList :: [Integer] = range(0, 500000);

equalityTest ( foldlStrict(max, 0, longList), 499999, Integer, performance_tests ) ;
equalityTest ( length(filter(\ x::Integer -> x < 0, longList)), 0, Integer, performance_tests ) ;
equalityTest ( length(filter(\ x::Integer -> x % 2 == 0, longList)), 250000, Integer, performance_tests ) ;
equalityTest ( contains(-1, longList), false, Boolean, performance_tests ) ;
equalityTest ( last(longList), 499999, Integer, performance_tests ) ;
equalityTest ( take(2, drop(499999, longList)), [499999], [Integer], performance_tests ) ;
equalityTest ( null(dropWhile(\ x::Integer -> x >= 0, longList)), true, Boolean, performance_tests ) ;
equalityTest ( positionOf(499999, longList), 499999, Integer, performance_tests ) ;
equalityTest ( head(reverse(longList)), 499999, Integer, performance_tests ) ;

-- nub, uniq and remove, both where most elements are dropped and where none is
equalityTest ( take(4, nub(map(\ x::Integer -> x % 3, longList))), [0, 1, 2], [Integer], performance_tests ) ;
-- (nub compares every element with those it has kept, so here a part of the list)
equalityTest ( length(nub(take(5000, longList))), 5000, Integer, performance_tests ) ;
equalityTest ( take(3, uniq(map(\ x::Integer -> x / 250000, longList))), [0, 1], [Integer], performance_tests ) ;
equalityTest ( length(uniq(longList)), 500000, Integer, performance_tests ) ;
equalityTest ( take(2, remove(0, map(\ x::Integer -> if x == 400000 then 1 else 0, longList))), [1], [Integer], performance_tests ) ;
equalityTest ( length(remove(-1, longList)), 500000, Integer, performance_tests ) ;
equalityTest ( take(2, removeAll(take(100000, longList), [1, -1, 2])), [-1], [Integer], performance_tests ) ;
equalityTest ( length(removeAll([1, 2], longList)), 499998, Integer, performance_tests ) ;
equalityTest ( take(2, union(map(\ x::Integer -> 0, longList), [0])), [0], [Integer], performance_tests ) ;
equalityTest ( take(2, intersect(longList, [-1, 499999])), [499999], [Integer], performance_tests ) ;

-- The same where every cell of the list is an append cell that has not been
-- evaluated.  A function and not a global, so that each test gets its own cells.
fun appended [Integer] ::= xs::[Integer] = foldr(\ x::Integer rest::[Integer] -> [x] ++ rest, [], xs);

equalityTest ( foldlStrict(max, 0, appended(longList)), 499999, Integer, performance_tests ) ;
equalityTest ( length(filter(\ x::Integer -> x % 2 == 0, appended(longList))), 250000, Integer, performance_tests ) ;
equalityTest ( contains(-1, appended(longList)), false, Boolean, performance_tests ) ;
equalityTest ( last(appended(longList)), 499999, Integer, performance_tests ) ;
equalityTest ( take(2, drop(499999, appended(longList))), [499999], [Integer], performance_tests ) ;
equalityTest ( null(dropWhile(\ x::Integer -> x >= 0, appended(longList))), true, Boolean, performance_tests ) ;
equalityTest ( positionOf(499999, appended(longList)), 499999, Integer, performance_tests ) ;
equalityTest ( head(reverse(appended(longList))), 499999, Integer, performance_tests ) ;
equalityTest ( take(4, nub(appended(map(\ x::Integer -> x % 3, longList)))), [0, 1, 2], [Integer], performance_tests ) ;
equalityTest ( take(3, uniq(appended(map(\ x::Integer -> x / 250000, longList)))), [0, 1], [Integer], performance_tests ) ;
equalityTest ( length(remove(-1, appended(longList))), 500000, Integer, performance_tests ) ;
equalityTest ( length(removeAll([1, 2], appended(longList))), 499998, Integer, performance_tests ) ;
