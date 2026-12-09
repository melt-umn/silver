grammar stdlib:list_errors;

{-
 - Each case of this program ends in an error.  The .test files of this
 - directory run one case each and look for a line in what it prints.
 -
 - The cases filter, nubBy, nubBy-third, uniqBy, removeBy and removeAllBy raise
 - their error while a cell after the first of the result is computed.  The
 - Silver stack trace has to name the function then too, as it does for an error
 - in the first cell.
 -
 - In the case foldlStrict, an application of the operator returns the initial
 - value, which is an error, and the application that follows does not use it.
 - In the case foldlStrict-kept, an application is an error, and the application
 - that follows keeps it as the tail of its result without evaluating it.
 - foldlStrict evaluates each application, so both folds raise the error.  With
 - foldl neither does: test/performance/Lazy.sv has the same two folds.
 -
 - In the case overflow, the error is a stack overflow inside the predicate of
 - filter, under a consumer that needs stack for every cell.  The handler that
 - names filter then runs with little stack left, and has to name it all the
 - same.  The predicate is 200 calls deep: deep enough that the overflow is
 - inside it, and no deeper, because the calls that return leave their stack
 - to the handler.  trace-overflow.test sets the stack to 1 MB, because the
 - default is not the same on every platform: at 2 MB a handler that fails at
 - 1 MB can pass, and at 16 MB nothing overflows.
 -
 - In the case removeAllBy-order the list of elements to remove ends in an error
 - and the list to remove them from is an error.  removeAllBy goes through the
 - elements to remove before it looks at the other list, so the error is that
 - of the first.
 -
 - The test driver runs the .test files of a directory in the order of their
 - names, so the .test file of a new case needs a name that sorts after
 - build.test.
 -}

-- An equality function that is never true, and fails on a second argument of 'bad'.
fun failsOn Boolean ::= bad::Integer  x::Integer  y::Integer =
  if y == bad then error("compared with " ++ toString(bad)) else false;

-- Needs stack for every cell of its argument.
fun sumr Integer ::= l::[Integer] = if null(l) then 0 else head(l) + sumr(tail(l));

-- Needs stack for k calls, then is true.
fun depth Boolean ::= k::Integer = if k <= 0 then true else depth(k - 1);

function main
IO<Integer> ::= args::[String]
{
  local result::Integer =
    case head(args) of
    | "filter" -> length(filter(\ x::Integer -> if x == 2 then error("tested 2") else true, [1, 2]))
    | "nubBy" -> length(nubBy(failsOn(2, _, _), [1, 2]))
    | "nubBy-third" -> length(nubBy(failsOn(3, _, _), [1, 2, 3]))
    | "uniqBy" -> length(uniqBy(failsOn(3, _, _), [1, 2, 3]))
    | "removeBy" -> length(removeBy(failsOn(2, _, _), 0, [1, 2]))
    | "removeAllBy" -> length(removeAllBy(failsOn(2, _, _), [0], [1, 2]))
    | "foldlStrict" -> foldlStrict(\ a::Integer x::Integer -> if x > 1 then x else a, error("no element above 1"), [1, 2])
    | "foldlStrict-kept" -> head(foldlStrict(\ acc::[Integer] x::Integer -> if x == 0 then error("folded over 0") else x :: acc, [], [0, 1]))
    | "overflow" -> sumr(filter(\ x::Integer -> depth(200), range(0, 100000)))
    | "removeAllBy-order" -> length(removeAllBy(\ x::Integer y::Integer -> false, 1 :: error("went through ys"), error("demanded xs")))
    | _ -> error("no such case")
    end;

  return do {
    print(toString(result) ++ "\n");
    return 0;
  };
}
