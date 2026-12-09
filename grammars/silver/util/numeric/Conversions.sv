grammar silver:util:numeric;

@{-
  Types that can be converted into a Double, a Long and a BigInteger.

  This class provides the overloaded toDouble, toLong and toBigInteger
  functions, as ConvertiblePrim provides toInteger and toFloat. Its instances
  are String, Integer, Float, Double, Long and BigInteger.

  A conversion that cannot be exact fails or rounds:

  * `toLong`, `toBigInteger` and `toInteger` of a Double or Float drop the
    fraction, so `toLong` of `toDouble("-2.9")` is -2. `toLong` of a Double,
    Float or BigInteger, and `toInteger` of a Double, Long or BigInteger,
    fail with a Java ArithmeticException if the result does not fit.
    `toInteger` of a Float is that of silver:core: it stops at the largest
    and the smallest Integer and is 0 for a NaN.
  * `toLong` and `toBigInteger` of a NaN or an infinity, and `toInteger` of a
    Double that is one, fail with a Java NumberFormatException. So do
    `toDouble` (and `toFloat`) of a String that Java's `Double.valueOf` does
    not accept (it accepts white space around the number, `NaN` and
    `Infinity`), and `toLong`, `toBigInteger` (and `toInteger`) of a String
    that is not digits with an optional sign or whose number does not fit.
  * `toDouble` (and `toFloat`) rounds to the nearest value of the type, which
    is an infinity for a number too large for it.

  `toDouble` of a Float is exact: it keeps the binary value of the Float, so
  `toDouble(0.1)` is 0.10000000149011612 and not `toDouble("0.1")`. `toLong`
  and `toBigInteger` of a Float are those of its `toDouble`.
-}
class ConvertibleNumeric a {
  @{- Convert a value into a Double -}
  toDouble :: (Double ::= a);

  @{- Convert a value into a Long -}
  toLong :: (Long ::= a);

  @{- Convert a value into a BigInteger -}
  toBigInteger :: (BigInteger ::= a);
}

instance ConvertibleNumeric String {
  toDouble = stringToDouble;
  toLong = stringToLong;
  toBigInteger = stringToBigInteger;
}

function stringToDouble
Double ::= x::String
{
  return error("Foreign function");
} foreign {
  "java" : return "Double.valueOf(%x%.toString())";
}

function stringToLong
Long ::= x::String
{
  return error("Foreign function");
} foreign {
  "java" : return "Long.valueOf(%x%.toString())";
}

function stringToBigInteger
BigInteger ::= x::String
{
  return error("Foreign function");
} foreign {
  "java" : return "new java.math.BigInteger(%x%.toString())";
}

instance ConvertibleNumeric Integer {
  toDouble = integerToDouble;
  toLong = integerToLong;
  toBigInteger = integerToBigInteger;
}

function integerToDouble
Double ::= x::Integer
{
  return error("Foreign function");
} foreign {
  "java" : return "Double.valueOf(%x%.doubleValue())";
}

function integerToLong
Long ::= x::Integer
{
  return error("Foreign function");
} foreign {
  "java" : return "Long.valueOf(%x%.longValue())";
}

function integerToBigInteger
BigInteger ::= x::Integer
{
  return error("Foreign function");
} foreign {
  "java" : return "java.math.BigInteger.valueOf(%x%.longValue())";
}

instance ConvertibleNumeric Float {
  toDouble = floatToDouble;
  toLong = compose(doubleToLong, floatToDouble);
  toBigInteger = compose(doubleToBigInteger, floatToDouble);
}

function floatToDouble
Double ::= x::Float
{
  return error("Foreign function");
} foreign {
  "java" : return "Double.valueOf(%x%.doubleValue())";
}

instance ConvertibleNumeric Double {
  toDouble = id;
  toLong = doubleToLong;
  toBigInteger = doubleToBigInteger;
}

function doubleToLong
Long ::= x::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "new java.math.BigDecimal((double)%x%).toBigInteger().longValueExact()";
}

function doubleToBigInteger
BigInteger ::= x::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "new java.math.BigDecimal((double)%x%).toBigInteger()";
}

instance ConvertibleNumeric Long {
  toDouble = longToDouble;
  toLong = id;
  toBigInteger = longToBigInteger;
}

function longToDouble
Double ::= x::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "((double)(long)%x%)";
}

function longToBigInteger
BigInteger ::= x::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "java.math.BigInteger.valueOf((long)%x%)";
}

instance ConvertibleNumeric BigInteger {
  toDouble = bigIntegerToDouble;
  toLong = bigIntegerToLong;
  toBigInteger = id;
}

function bigIntegerToDouble
Double ::= x::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%x%.doubleValue()";
}

function bigIntegerToLong
Long ::= x::BigInteger
{
  return error("Foreign function");
} foreign {
  "java" : return "%x%.longValueExact()";
}
