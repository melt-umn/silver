grammar silver:util:numeric;

@@{-
 - Double, Long and BigInteger: 64-bit floating point, 64-bit integers and
 - integers of any size, as foreign types over the Java classes of those names.
 - This grammar is meant to be imported unqualified.
 -}

@{--
 - An integer of any size. Its arithmetic is exact and cannot overflow.
 -
 - The arithmetic and comparison operators work on a BigInteger through its
 - instances of the classes that provide them for Integer, and `toString`,
 - `toInteger`, `toFloat` and `toBoolean` through ConvertiblePrim. As on
 - Integer, `/` rounds toward zero and `%` has the sign of its left operand.
 - `toInteger` and `toLong` fail with a Java ArithmeticException if the number
 - does not fit.
 -
 - There is no BigInteger literal. `toBigInteger(5)` converts an Integer, and
 - `toBigInteger("18446744073709551615")` a number that does not fit one.
 -
 - Like any foreign type, a BigInteger has no literal patterns (match with a
 - `when` guard), `genericShow` prints it as `<OBJ 5>`, and a tree that holds
 - one cannot be serialized, reified or rewritten with `silver:rewrite`
 - (strategy attributes work).
 -}
type BigInteger foreign = "java.math.BigInteger";

instance Eq BigInteger {
  eq = eqBigInteger;
}

function eqBigInteger
Boolean ::= x::BigInteger y::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%x%.equals(%y%)";
}

instance Ord BigInteger {
  compare = compareBigInteger;
}

function compareBigInteger
Integer ::= x::BigInteger y::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%x%.compareTo(%y%)";
}

instance Semiring BigInteger {
  add = addBigInteger;
  zero = integerToBigInteger(0);
  mul = mulBigInteger;
  one = integerToBigInteger(1);
}

function addBigInteger
BigInteger ::= a::BigInteger b::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%a%.add(%b%)";
}

function mulBigInteger
BigInteger ::= a::BigInteger b::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%a%.multiply(%b%)";
}

instance Ring BigInteger {
  sub = subBigInteger;
  negate = negateBigInteger;
}

function subBigInteger
BigInteger ::= a::BigInteger b::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%a%.subtract(%b%)";
}

function negateBigInteger
BigInteger ::= a::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%a%.negate()";
}

instance CommutativeRing BigInteger {}

instance EuclideanRing BigInteger {
  degree = degreeBigInteger;
  div = divBigInteger;
  mod = modBigInteger;
}

-- The absolute value, as for Integer, but no larger than an Integer can be,
-- so the degree-mod law of EuclideanRing holds only for a divisor of
-- magnitude at most 2147483647. gcd and lcm do not call degree.
function degreeBigInteger
Integer ::= x::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%x%.abs().min(java.math.BigInteger.valueOf(Integer.MAX_VALUE)).intValue()";
}

function divBigInteger
BigInteger ::= a::BigInteger b::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%a%.divide(%b%)";
}

function modBigInteger
BigInteger ::= a::BigInteger b::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%a%.remainder(%b%)";
}

instance ConvertiblePrim BigInteger {
  toString = bigIntegerToString;
  toInteger = bigIntegerToInteger;
  toFloat = bigIntegerToFloat;
  toBoolean = \ x::BigInteger -> x != zero;
}

function bigIntegerToString
String ::= x::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "new common.StringCatter(%x%.toString())";
}

function bigIntegerToInteger
Integer ::= x::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%x%.intValueExact()";
}

function bigIntegerToFloat
Float ::= x::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%x%.floatValue()";
}
