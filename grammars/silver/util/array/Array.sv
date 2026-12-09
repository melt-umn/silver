grammar silver:util:array;

@@{-
   - One should always import this via 'import silver:util:array as ...'
   - The names are too general otherwise.
   -}

@{--
 - An immutable array: a fixed number of elements, indexed from 0 in constant time.
 -
 - An array is strict in its length and lazy in its elements, like a list whose
 - spine has been evaluated. An element is evaluated the first time it is
 - demanded, and at most once. The documentation of each function says what
 - calling it evaluates.
 -
 - `length`, `==`, `compare` (and so `<`, `<=`, ...), `++`, `mempty` and
 - `concat` work on arrays through the instances of Length, Eq, Ord, Semigroup
 - and Monoid.
 -}
type Array<a> foreign = "Object[]";

@{--
 - Returns a new, empty, array.
 -}
fun empty Array<a> ::= = fromList([]);

@{--
 - Converts a list to an array.
 -
 - Evaluates the spine of the list, but not its elements.
 -
 - @param lst  The elements of the array, in order
 - @return  An array of the same length as 'lst'
 -}
function fromList
Array<a> ::= lst::[a]
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.fromList(%lst%)";
}

@{--
 - Builds an array of a given length, with f(i) as the element at each index i.
 -
 - Evaluates 'n' and 'f', but does not call 'f'. 'f' is called for an index
 - when the element at that index is first demanded, so at most once per index
 - and in the order in which the elements are demanded.
 -
 - 'f' may index the array that is being built, as long as no element depends
 - on itself.
 -
 - @warning An element that demands other elements nests their evaluation
 - inside its own. If each element depends on the one before it, demanding the
 - last element first can overflow the stack; demand the elements in index
 - order (as foldl does) instead.
 -
 - @param n  The length of the array. If negative, the array is empty.
 - @param f  The function giving the element at each index from 0 to n - 1
 - @return  An array of length 'n'
 -}
function tabulate
Array<a> ::= n::Integer  f::(a ::= Integer)
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.tabulate(originCtx, %n%, %f%)";
}

@{--
 - Returns the element at an index of an array, in constant time.
 -
 - Evaluates 'i', the array, and the element that is returned.
 -
 - @param i  The index of the element, from 0 to length(arr) - 1
 - @param arr  The array to index
 - @return  The element of 'arr' at index 'i'. If 'i' is out of range, crash.
 -}
function index
a ::= i::Integer  arr::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.index(%i%, %arr%)";
}

@{--
 - Looks up the element at an index of an array, in constant time.
 -
 - Evaluates 'i' and, unless it is negative, the array. Does not evaluate the
 - element.
 -
 - @param i  The index of the element
 - @param arr  The array to index
 - @return  The element of 'arr' at index 'i', or nothing if 'i' is out of range.
 -}
fun lookup Maybe<a> ::= i::Integer  arr::Array<a> =
  if 0 <= i && i < length(arr) then just(index(i, arr)) else nothing();

@{--
 - Converts an array back to a list, in index order.
 -
 - Evaluates the array, but not its elements.
 -}
function toList
[a] ::= arr::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.toList(%arr%)";
}

@{--
 - Applies a function to each element of an array.
 -
 - Evaluates 'f' and the array, but does not call 'f' or evaluate any element.
 - 'f' is called for an element when the corresponding element of the result
 - is first demanded, so at most once per element.
 -
 - Array is a foreign type, and so cannot be an instance of Functor.
 -
 - @param f  The function to apply to each element
 - @param arr  The array to map over
 - @return  An array of the same length as 'arr'
 -}
function map
Array<b> ::= f::(b ::= a)  arr::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.map(originCtx, %f%, %arr%)";
}

@{--
 - Applies an operator left-associatively over an array.
 -
 - Calls 'f' once per element, in index order, and evaluates the result of
 - each call before the next one. Unlike foldl on a list, this uses the same
 - amount of stack for an array of any length. 'i' and the elements are only
 - evaluated if 'f' demands them.
 -
 - @param f  The operator to apply
 - @param i  The value to "start with"
 - @param arr  The array to fold
 - @return  The result of the function applied left-associatively to the array.
 -}
function foldl
b ::= f::(b ::= b a)  i::b  arr::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.foldl(originCtx, %f%, %?i?%, %arr%)";
}

@{--
 - Applies an operator right-associatively over an array.
 -
 - Calls 'f' once per element, from the last index to the first, and evaluates
 - the result of each call before the next one. Unlike foldr on a list, this
 - uses the same amount of stack for an array of any length, but 'f' cannot end
 - the fold early by ignoring its second argument. 'i' and the elements are
 - only evaluated if 'f' demands them.
 -
 - @param f  The operator to apply
 - @param i  The "end element" to combine with the last element of the array
 - @param arr  The array to fold
 - @return  The result of the function applied right-associatively to the array.
 -}
function foldr
b ::= f::(b ::= a b)  i::b  arr::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.foldr(originCtx, %f%, %?i?%, %arr%)";
}

@{--
 - Returns the number of elements in an array, in constant time.
 - This is 'length' for arrays, and that is how you should call it.
 -
 - Evaluates the array, but not its elements.
 -}
function arrayLength
Integer ::= arr::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.length(%arr%)";
}

@{--
 - Concatenates a list of arrays into one array, copying each array once.
 - This is 'concat' for arrays, and 'l ++ r' is the same as concat([l, r]).
 -
 - Evaluates the list and the arrays in it, but not their elements.
 -}
function concatArrays
Array<a> ::= arrs::[Array<a>]
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.concat(%arrs%)";
}

@{--
 - Determines if two arrays have the same length and equal elements.
 -
 - Evaluates both arrays. If they have the same length, calls 'eq' on the
 - elements at each index, in index order, until it returns false.
 -
 - @param eq  The equality function to use on elements
 - @param l  The first array
 - @param r  The second array
 - @return  True if the arrays have the same length and 'eq' returns true at
 -   every index, false otherwise.
 -}
function eqBy
Boolean ::= eq::(Boolean ::= a a)  l::Array<a>  r::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.eqBy(originCtx, %eq%, %l%, %r%)";
}

@{--
 - Compares two arrays lexicographically, as lists are compared.
 -
 - Evaluates both arrays, and calls 'cmp' on the elements at each index of
 - both arrays, in index order, until it returns a non-zero value.
 -
 - @param cmp  The comparison function to use on elements
 - @param l  The first array
 - @param r  The second array
 - @return  The first non-zero result of 'cmp', if any. Otherwise, a negative
 -   value if 'l' is shorter than 'r', zero if they have the same length, and
 -   a positive value if 'l' is longer.
 -}
function compareBy
Integer ::= cmp::(Integer ::= a a)  l::Array<a>  r::Array<a>
{
  return error("NYI");
} foreign {
  "java" : return "common.rawlib.RawArray.compareBy(originCtx, %cmp%, %l%, %r%)";
}

instance Length Array<a> {
  length = arrayLength;
}

instance Eq a => Eq Array<a> {
  eq = eqBy(eq, _, _);
}

instance Ord a => Ord Array<a> {
  compare = compareBy(compare, _, _);
}

instance Semigroup Array<a> {
  append = \ l::Array<a> r::Array<a> -> concatArrays([l, r]);
}

instance Monoid Array<a> {
  mempty = empty();
  concat = concatArrays;
}
