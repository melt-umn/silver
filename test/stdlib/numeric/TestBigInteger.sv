
import silver:testing;
import silver:util:numeric;
import stdlib;

-- the largest C uint64_t
global u64 :: BigInteger = toBigInteger("18446744073709551615");

-- arithmetic past the range of Long

equalityTest ( toString(u64 + one), "18446744073709551616", String, core_tests ) ;
equalityTest ( toString(u64 * u64), "340282366920938463426481119284349108225", String, core_tests ) ;
equalityTest ( toString(one - u64), "-18446744073709551614", String, core_tests ) ;
equalityTest ( toString(-u64), "-18446744073709551615", String, core_tests ) ;
equalityTest ( u64 * u64 / u64, u64, BigInteger, core_tests ) ;
equalityTest ( (u64 * u64 + one) % u64, one, BigInteger, core_tests ) ;
equalityTest ( product(repeat(toBigInteger(2), 64)), u64 + one, BigInteger, core_tests ) ;
equalityTest ( toString(product(map(toBigInteger, range(1, 31)))), "265252859812191058636308480000000", String, core_tests ) ;

-- / and % round toward zero, as on Integer

equalityTest ( toBigInteger(-7) / toBigInteger(2), toBigInteger(-7 / 2), BigInteger, core_tests ) ;
equalityTest ( toBigInteger(-7) % toBigInteger(2), toBigInteger(-7 % 2), BigInteger, core_tests ) ;
equalityTest ( toBigInteger(7) / toBigInteger(-2), toBigInteger(7 / -2), BigInteger, core_tests ) ;
equalityTest ( toBigInteger(7) % toBigInteger(-2), toBigInteger(7 % -2), BigInteger, core_tests ) ;

-- comparison

equalityTest ( u64 == toBigInteger("18446744073709551615"), true, Boolean, core_tests ) ;
equalityTest ( u64 == u64 + one, false, Boolean, core_tests ) ;
equalityTest ( u64 != u64 + one, true, Boolean, core_tests ) ;
equalityTest ( u64 != u64, false, Boolean, core_tests ) ;
equalityTest ( u64 < u64 + one, true, Boolean, core_tests ) ;
equalityTest ( u64 < u64, false, Boolean, core_tests ) ;
equalityTest ( u64 <= u64, true, Boolean, core_tests ) ;
equalityTest ( u64 + one <= u64, false, Boolean, core_tests ) ;
equalityTest ( u64 > -u64, true, Boolean, core_tests ) ;
equalityTest ( u64 > u64, false, Boolean, core_tests ) ;
equalityTest ( u64 >= u64, true, Boolean, core_tests ) ;
equalityTest ( -u64 >= u64, false, Boolean, core_tests ) ;
equalityTest ( compare(u64, u64 + one), -1, Integer, core_tests ) ;
equalityTest ( compare(u64 + one, u64), 1, Integer, core_tests ) ;
equalityTest ( compare(u64, u64), 0, Integer, core_tests ) ;
equalityTest ( max(u64, -u64), u64, BigInteger, core_tests ) ;
equalityTest ( min(u64, -u64), -u64, BigInteger, core_tests ) ;

-- library code over the classes

equalityTest ( sort([u64, zero, -u64, one]), [-u64, zero, one, u64], [BigInteger], core_tests ) ;
equalityTest ( gcd(u64 * toBigInteger(6), u64 * toBigInteger(4)), u64 * toBigInteger(2), BigInteger, core_tests ) ;
equalityTest ( lcm(toBigInteger(4), toBigInteger(6)), toBigInteger(12), BigInteger, core_tests ) ;
equalityTest ( fromInteger(-5), toBigInteger(-5), BigInteger, core_tests ) ;
equalityTest ( degree(toBigInteger(-5)), 5, Integer, core_tests ) ;
equalityTest ( degree(-u64), 2147483647, Integer, core_tests ) ;

-- to the primitive types

equalityTest ( toInteger(toBigInteger(2147483647)), 2147483647, Integer, core_tests ) ;
equalityTest ( toInteger(toBigInteger("-2147483648")), -2147483648, Integer, core_tests ) ;
equalityTest ( toString(toFloat(u64)), "1.8446744E19", String, core_tests ) ;
equalityTest ( toFloat(toBigInteger("18014399583223809")), toFloat(toBigInteger("18014400656965632")), Float, core_tests ) ;
equalityTest ( toString(toFloat(u64 * u64 * u64)), "Infinity", String, core_tests ) ;
equalityTest ( toBoolean(toBigInteger(0)), false, Boolean, core_tests ) ;
equalityTest ( toBoolean(-u64), true, Boolean, core_tests ) ;

-- from the other types

equalityTest ( toBigInteger(u64), u64, BigInteger, core_tests ) ;
equalityTest ( toString(toBigInteger(toLong("9223372036854775807")) + one), "9223372036854775808", String, core_tests ) ;
equalityTest ( toBigInteger(toDouble("-2.9")), toBigInteger(-2), BigInteger, core_tests ) ;
-- the binary value of the Double nearest to 10^30
equalityTest ( toString(toBigInteger(toDouble("1e30"))), "1000000000000000019884624838656", String, core_tests ) ;
-- and of the Float nearest to 10^20
equalityTest ( toString(toBigInteger(100000000000000000000.0)), "100000002004087734272", String, core_tests ) ;
equalityTest ( toBigInteger(2.9), toBigInteger(2), BigInteger, core_tests ) ;
