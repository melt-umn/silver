grammar silver:util:numeric;

@{--
 - A double-precision floating point number: an IEEE 754 binary64, with 15 to
 - 17 significant decimal digits where Float has 6 to 9.
 -
 - The arithmetic and comparison operators work on a Double through its
 - instances of the classes that provide them for Float, and `toString`,
 - `toInteger`, `toFloat` and `toBoolean` through ConvertiblePrim. `toInteger`
 - drops the fraction, and fails if the result does not fit an Integer.
 -
 - `%` on a Double is always zero, as `mod` of the Float instance is, and the
 - compiler does not warn of it as it does of `%` on a Float.
 -
 - There is no Double literal. A literal such as `0.1` is a Float, with about
 - 7 significant digits, and `toDouble` keeps the binary value of a Float:
 - `toDouble(0.1)` is 0.10000000149011612, and not `toDouble("0.1")`, the
 - Double nearest to 0.1. Write a constant as a String,
 - `toDouble("3.141592653589793")`, or compute it from exact values,
 - `toDouble(1) / toDouble(3)`.
 -
 - Like any foreign type, a Double has no literal patterns (match with a `when`
 - guard), `genericShow` prints it as `<OBJ 0.5>`, and a tree that holds one
 - cannot be serialized, reified or rewritten with `silver:rewrite` (strategy
 - attributes work).
 -}
type Double foreign = "Double";

instance Eq Double {
  eq = eqDouble;
  neq = neqDouble;
}

function eqDouble
Boolean ::= x::Double y::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% == (double)%y%)";
}

function neqDouble
Boolean ::= x::Double y::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% != (double)%y%)";
}

instance Ord Double {
  lt = ltDouble;
  lte = lteDouble;
  gt = gtDouble;
  gte = gteDouble;
}

function ltDouble
Boolean ::= x::Double y::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% < (double)%y%)";
}

function lteDouble
Boolean ::= x::Double y::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% <= (double)%y%)";
}

function gtDouble
Boolean ::= x::Double y::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% > (double)%y%)";
}

function gteDouble
Boolean ::= x::Double y::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% >= (double)%y%)";
}

instance Semiring Double {
  add = addDouble;
  zero = integerToDouble(0);
  mul = mulDouble;
  one = integerToDouble(1);
}

function addDouble
Double ::= a::Double b::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%a% + (double)%b%)";
}

function mulDouble
Double ::= a::Double b::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%a% * (double)%b%)";
}

instance Ring Double {
  sub = subDouble;
  negate = negateDouble;
}

function subDouble
Double ::= a::Double b::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%a% - (double)%b%)";
}

function negateDouble
Double ::= a::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(-(double)%a%)";
}

instance CommutativeRing Double {}

instance DivisionRing Double {
  recip = \ a::Double -> one / a;
}

-- degree and mod are those of the Float instance.
instance EuclideanRing Double {
  degree = \ _ -> 1;
  div = divDouble;
  mod = \ a::Double b::Double -> zero;
}

function divDouble
Double ::= a::Double b::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "(%a% / (double)%b%)";
}

instance Field Double {}

instance ConvertiblePrim Double {
  toString = doubleToString;
  toInteger = doubleToInteger;
  toFloat = doubleToFloat;
  toBoolean = \ x::Double -> x != zero;
}

function doubleToString
String ::= x::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "new common.StringCatter(String.valueOf(%x%))";
}

function doubleToInteger
Integer ::= x::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "new java.math.BigDecimal((double)%x%).toBigInteger().intValueExact()";
}

function doubleToFloat
Float ::= x::Double
{
  return error("Foreign function");
} foreign {
  "java" : return "((float)(double)%x%)";
}
