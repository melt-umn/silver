
import silver:testing;
import silver:util:numeric;
import stdlib;

global third :: Double = toDouble(1) / toDouble(3);
global inf :: Double = one / zero;
global nan :: Double = zero / zero;

-- precision: each of these comes out differently in a Float

equalityTest ( toString(third), "0.3333333333333333", String, core_tests ) ;
equalityTest ( toString(toDouble("0.1") + toDouble("0.2")), "0.30000000000000004", String, core_tests ) ;
equalityTest ( toDouble("0.1") + toDouble("0.2") == toDouble("0.3"), false, Boolean, core_tests ) ;
equalityTest ( toDouble("0.1") + toDouble("0.2") > toDouble("0.3"), true, Boolean, core_tests ) ;
equalityTest ( toDouble(16777216) + one == toDouble(16777216), false, Boolean, core_tests ) ;
equalityTest ( toString(toDouble(16777217)), "1.6777217E7", String, core_tests ) ;
equalityTest ( toString(sum(repeat(toDouble("0.001"), 1000))), "1.0000000000000007", String, core_tests ) ;
equalityTest ( toInteger(toDouble("0.29") * toDouble(100)), 28, Integer, core_tests ) ;

-- a literal is a Float before toDouble sees it, and toDouble keeps its binary value

equalityTest ( toString(toDouble(0.1)), "0.10000000149011612", String, core_tests ) ;
equalityTest ( toDouble(0.1) == toDouble("0.1"), false, Boolean, core_tests ) ;
equalityTest ( toString(toDouble(0.1) + toDouble(0.2)), "0.30000000447034836", String, core_tests ) ;
equalityTest ( toString(toDouble(3.141592653589793)), "3.1415927410125732", String, core_tests ) ;
equalityTest ( toString(toDouble("3.141592653589793")), "3.141592653589793", String, core_tests ) ;
equalityTest ( toDouble(33554448.0), toDouble(33554448), Double, core_tests ) ;
equalityTest ( toString(toDouble(1.0 / 3.0)), "0.3333333432674408", String, core_tests ) ;

-- arithmetic

equalityTest ( toDouble(7) - toDouble("0.5"), toDouble("6.5"), Double, core_tests ) ;
equalityTest ( toDouble(3) * toDouble("0.5"), toDouble("1.5"), Double, core_tests ) ;
equalityTest ( toDouble(7) / toDouble(2), toDouble("3.5"), Double, core_tests ) ;
equalityTest ( -third, toDouble(-1) / toDouble(3), Double, core_tests ) ;
equalityTest ( recip(toDouble(4)), toDouble("0.25"), Double, core_tests ) ;
equalityTest ( leftDiv(one, toDouble(4)), toDouble("0.25"), Double, core_tests ) ;
-- zero, as mod of the Float instance
equalityTest ( toDouble(7) % toDouble(2), zero, Double, core_tests ) ;
equalityTest ( degree(third), 1, Integer, core_tests ) ;

-- comparison

equalityTest ( third == toDouble("0.3333333333333333"), true, Boolean, core_tests ) ;
equalityTest ( third != third + one, true, Boolean, core_tests ) ;
equalityTest ( third != third, false, Boolean, core_tests ) ;
equalityTest ( third < one, true, Boolean, core_tests ) ;
equalityTest ( third < third, false, Boolean, core_tests ) ;
equalityTest ( third <= third, true, Boolean, core_tests ) ;
equalityTest ( one <= third, false, Boolean, core_tests ) ;
equalityTest ( one > third, true, Boolean, core_tests ) ;
equalityTest ( third > third, false, Boolean, core_tests ) ;
equalityTest ( third >= third, true, Boolean, core_tests ) ;
equalityTest ( third >= one, false, Boolean, core_tests ) ;
equalityTest ( compare(third, one), -1, Integer, core_tests ) ;
equalityTest ( compare(one, third), 1, Integer, core_tests ) ;
equalityTest ( compare(third, third), 0, Integer, core_tests ) ;
equalityTest ( max(third, one), one, Double, core_tests ) ;
equalityTest ( min(third, one), third, Double, core_tests ) ;

-- library code over the classes

equalityTest ( sort([one, zero, third]), [zero, third, one], [Double], core_tests ) ;
equalityTest ( product(map(toDouble, [1, 2, 3, 4])), toDouble(24), Double, core_tests ) ;
equalityTest ( fromInteger(-5), toDouble(-5), Double, core_tests ) ;

-- infinities and NaN

equalityTest ( toString(inf), "Infinity", String, core_tests ) ;
equalityTest ( toString(-inf), "-Infinity", String, core_tests ) ;
equalityTest ( toString(nan), "NaN", String, core_tests ) ;
equalityTest ( nan == nan, false, Boolean, core_tests ) ;
equalityTest ( nan != nan, true, Boolean, core_tests ) ;
equalityTest ( toDouble("1e999"), inf, Double, core_tests ) ;

-- to the primitive types

equalityTest ( toInteger(toDouble("2.9")), 2, Integer, core_tests ) ;
equalityTest ( toInteger(toDouble("-2.9")), -2, Integer, core_tests ) ;
equalityTest ( toInteger(toDouble("2147483647.9")), 2147483647, Integer, core_tests ) ;
equalityTest ( toInteger(toDouble("-2147483648.9")), -2147483648, Integer, core_tests ) ;
equalityTest ( toFloat(toDouble("0.1")), 0.1, Float, core_tests ) ;
equalityTest ( toFloat(third), 1.0 / 3.0, Float, core_tests ) ;
equalityTest ( toString(toFloat(toDouble("1e300"))), "Infinity", String, core_tests ) ;
equalityTest ( toBoolean(toDouble("0.0")), false, Boolean, core_tests ) ;
equalityTest ( toBoolean(toDouble("-0.0")), false, Boolean, core_tests ) ;
equalityTest ( toBoolean(third), true, Boolean, core_tests ) ;
equalityTest ( toBoolean(-third), true, Boolean, core_tests ) ;

-- from the other types

equalityTest ( toDouble(third), third, Double, core_tests ) ;
equalityTest ( toDouble(-5), toDouble("-5.0"), Double, core_tests ) ;
-- 2^53 + 1 is halfway between two Doubles
equalityTest ( toDouble(toLong("9007199254740993")), toDouble("9007199254740992"), Double, core_tests ) ;
equalityTest ( toString(toDouble(toLong("9223372036854775807"))), "9.223372036854776E18", String, core_tests ) ;
-- 2^53 - 1 has more bits than a Float holds
equalityTest ( toLong(toDouble(toLong("9007199254740991"))), toLong("9007199254740991"), Long, core_tests ) ;
equalityTest ( toBigInteger(toDouble(toBigInteger("9007199254740991"))), toBigInteger("9007199254740991"), BigInteger, core_tests ) ;
equalityTest ( toString(toDouble(toBigInteger("18446744073709551615"))), "1.8446744073709552E19", String, core_tests ) ;
equalityTest ( toDouble(product(repeat(toBigInteger(10), 400))), inf, Double, core_tests ) ;
