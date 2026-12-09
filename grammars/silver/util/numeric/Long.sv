grammar silver:util:numeric;

@{--
 - A 64-bit signed integer, from -9223372036854775808 to 9223372036854775807.
 -
 - The arithmetic and comparison operators work on a Long through its
 - instances of the classes that provide them for Integer, and `toString`,
 - `toInteger`, `toFloat` and `toBoolean` through ConvertiblePrim. As on
 - Integer, `/` rounds toward zero and `%` has the sign of its left operand.
 -
 - Unlike Integer, a Long does not wrap around: `+`, `-`, `*`, negation and
 - `/` fail with a Java ArithmeticException when the result does not fit, and
 - so does `toInteger` of a Long that does not fit an Integer.
 -
 - There is no Long literal. `toLong(5)` converts an Integer, and
 - `toLong("9223372036854775807")` a number that does not fit one.
 -
 - Like any foreign type, a Long has no literal patterns (match with a `when`
 - guard), `genericShow` prints it as `<OBJ 5>`, and a tree that holds one
 - cannot be serialized, reified or rewritten with `silver:rewrite` (strategy
 - attributes work).
 -}
type Long foreign = "Long";

instance Eq Long {
  eq = eqLong;
  neq = neqLong;
}

function eqLong
Boolean ::= x::Long y::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% == (long)%y%)";
}

function neqLong
Boolean ::= x::Long y::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% != (long)%y%)";
}

instance Ord Long {
  compare = compareLong;
  lt = ltLong;
  lte = lteLong;
  gt = gtLong;
  gte = gteLong;
}

function compareLong
Integer ::= x::Long y::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "Long.compare(%x%, %y%)";
}

function ltLong
Boolean ::= x::Long y::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% < (long)%y%)";
}

function lteLong
Boolean ::= x::Long y::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% <= (long)%y%)";
}

function gtLong
Boolean ::= x::Long y::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% > (long)%y%)";
}

function gteLong
Boolean ::= x::Long y::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(%x% >= (long)%y%)";
}

instance Semiring Long {
  add = addLong;
  zero = integerToLong(0);
  mul = mulLong;
  one = integerToLong(1);
}

function addLong
Long ::= a::Long b::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "Math.addExact((long)%a%, (long)%b%)";
}

function mulLong
Long ::= a::Long b::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "Math.multiplyExact((long)%a%, (long)%b%)";
}

instance Ring Long {
  sub = subLong;
  negate = negateLong;
}

function subLong
Long ::= a::Long b::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "Math.subtractExact((long)%a%, (long)%b%)";
}

function negateLong
Long ::= a::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "Math.negateExact((long)%a%)";
}

instance CommutativeRing Long {}

instance EuclideanRing Long {
  degree = degreeLong;
  div = divLong;
  mod = modLong;
}

-- The absolute value, as for Integer, but no larger than an Integer can be,
-- so the degree-mod law of EuclideanRing holds only for a divisor of
-- magnitude at most 2147483647. gcd and lcm do not call degree.
function degreeLong
Integer ::= x::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(int)Math.min(Math.abs(Math.max((long)%x%, -Long.MAX_VALUE)), (long)Integer.MAX_VALUE)";
}

-- The one quotient that does not fit is the smallest Long divided by -1.
function divLong
Long ::= a::Long b::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "((long)%b% == -1L ? Math.negateExact((long)%a%) : %a% / (long)%b%)";
}

function modLong
Long ::= a::Long b::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "(%a% % (long)%b%)";
}

instance ConvertiblePrim Long {
  toString = longToString;
  toInteger = longToInteger;
  toFloat = longToFloat;
  toBoolean = \ x::Long -> x != zero;
}

function longToString
String ::= x::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "new common.StringCatter(String.valueOf(%x%))";
}

function longToInteger
Integer ::= x::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "Math.toIntExact((long)%x%)";
}

function longToFloat
Float ::= x::Long
{
  return error("Foreign function");
} foreign {
  "java" : return "((float)(long)%x%)";
}
