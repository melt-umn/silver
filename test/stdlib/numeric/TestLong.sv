
import silver:testing;
import silver:util:numeric;
import silver:util:treemap as tm;
import stdlib;

global l31 :: Long = toLong(2147483647);
global maxLong :: Long = toLong("9223372036854775807");
global minLong :: Long = toLong("-9223372036854775808");

-- arithmetic past the range of Integer

equalityTest ( toString(l31 + one), "2147483648", String, core_tests ) ;
equalityTest ( toString(l31 * l31), "4611686014132420609", String, core_tests ) ;
equalityTest ( l31 * l31 - l31, toLong("4611686011984936962"), Long, core_tests ) ;
equalityTest ( -(l31 + one), toLong(-2147483648), Long, core_tests ) ;
equalityTest ( l31 * l31 / l31, l31, Long, core_tests ) ;
equalityTest ( l31 * l31 % toLong(1000), toLong(609), Long, core_tests ) ;
equalityTest ( maxLong + minLong, toLong(-1), Long, core_tests ) ;
equalityTest ( minLong / toLong(2), toLong("-4611686018427387904"), Long, core_tests ) ;
equalityTest ( minLong % toLong(-1), zero, Long, core_tests ) ;
-- a divisor of -1 has its own branch
equalityTest ( maxLong / toLong(-1), minLong + one, Long, core_tests ) ;
equalityTest ( toLong(7) / one, toLong(7), Long, core_tests ) ;

-- / and % round toward zero, as on Integer

equalityTest ( toLong(-7) / toLong(2), toLong(-7 / 2), Long, core_tests ) ;
equalityTest ( toLong(-7) % toLong(2), toLong(-7 % 2), Long, core_tests ) ;
equalityTest ( toLong(7) / toLong(-2), toLong(7 / -2), Long, core_tests ) ;
equalityTest ( toLong(7) % toLong(-2), toLong(7 % -2), Long, core_tests ) ;

-- comparison

equalityTest ( l31 * l31 == toLong("4611686014132420609"), true, Boolean, core_tests ) ;
equalityTest ( l31 == l31 + one, false, Boolean, core_tests ) ;
equalityTest ( l31 != l31 + one, true, Boolean, core_tests ) ;
equalityTest ( l31 != l31, false, Boolean, core_tests ) ;
-- equal, and not the same object
equalityTest ( l31 * l31 != toLong("4611686014132420609"), false, Boolean, core_tests ) ;
equalityTest ( minLong < maxLong, true, Boolean, core_tests ) ;
equalityTest ( maxLong < maxLong, false, Boolean, core_tests ) ;
equalityTest ( maxLong <= maxLong, true, Boolean, core_tests ) ;
equalityTest ( maxLong <= minLong, false, Boolean, core_tests ) ;
equalityTest ( maxLong > minLong, true, Boolean, core_tests ) ;
equalityTest ( maxLong > maxLong, false, Boolean, core_tests ) ;
equalityTest ( maxLong >= maxLong, true, Boolean, core_tests ) ;
equalityTest ( minLong >= maxLong, false, Boolean, core_tests ) ;

-- the difference of these does not fit a Long
equalityTest ( compare(minLong, maxLong), -1, Integer, core_tests ) ;
equalityTest ( compare(maxLong, minLong), 1, Integer, core_tests ) ;
equalityTest ( compare(l31, l31), 0, Integer, core_tests ) ;
equalityTest ( max(minLong, maxLong), maxLong, Long, core_tests ) ;
equalityTest ( min(minLong, maxLong), minLong, Long, core_tests ) ;

-- library code over the classes

equalityTest ( sum(map(toLong, [2147483647, 2147483647, 2147483647])), toLong("6442450941"), Long, core_tests ) ;
equalityTest ( product(repeat(toLong(2), 62)), toLong("4611686018427387904"), Long, core_tests ) ;
equalityTest ( sort([maxLong, zero, minLong, l31]), [minLong, zero, l31, maxLong], [Long], core_tests ) ;
equalityTest ( gcd(l31 * toLong(6), l31 * toLong(4)), l31 * toLong(2), Long, core_tests ) ;
equalityTest ( lcm(toLong(4), toLong(6)), toLong(12), Long, core_tests ) ;
equalityTest ( fromInteger(-5), toLong(-5), Long, core_tests ) ;
equalityTest ( contains(l31, [zero, l31]), true, Boolean, core_tests ) ;
equalityTest ( tm:lookup(maxLong, tm:add([(maxLong, "max"), (minLong, "min")], tm:empty())), ["max"], [String], core_tests ) ;
equalityTest ( just(maxLong), just(toLong("9223372036854775807")), Maybe<Long>, core_tests ) ;
equalityTest ( degree(toLong(-5)), 5, Integer, core_tests ) ;
equalityTest ( degree(minLong), 2147483647, Integer, core_tests ) ;

-- to the primitive types

equalityTest ( toString(minLong), "-9223372036854775808", String, core_tests ) ;
equalityTest ( toInteger(l31), 2147483647, Integer, core_tests ) ;
equalityTest ( toInteger(toLong(-2147483648)), -2147483648, Integer, core_tests ) ;
equalityTest ( toFloat(toLong(3)), 3.0, Float, core_tests ) ;
equalityTest ( toString(toFloat(maxLong)), "9.223372E18", String, core_tests ) ;
-- 2^54 + 2^30 + 1 is just above halfway between two Floats
equalityTest ( toFloat(toLong("18014399583223809")), toFloat(toLong("18014400656965632")), Float, core_tests ) ;
equalityTest ( toBoolean(toLong(0)), false, Boolean, core_tests ) ;
equalityTest ( toBoolean(minLong), true, Boolean, core_tests ) ;

-- from the other types

equalityTest ( toLong("5"), toLong(5), Long, core_tests ) ;
equalityTest ( toLong("+5"), toLong(5), Long, core_tests ) ;
equalityTest ( toLong(l31), l31, Long, core_tests ) ;
equalityTest ( toLong(toBigInteger("9223372036854775807")), maxLong, Long, core_tests ) ;
equalityTest ( toLong(toBigInteger("-9223372036854775808")), minLong, Long, core_tests ) ;
equalityTest ( toLong(toDouble("2.9")), toLong(2), Long, core_tests ) ;
equalityTest ( toLong(toDouble("-2.9")), toLong(-2), Long, core_tests ) ;
-- the largest Double below 2^63, and -2^63
equalityTest ( toLong(toDouble("9.223372036854775E18")), toLong("9223372036854774784"), Long, core_tests ) ;
equalityTest ( toLong(toDouble("-9.223372036854775808E18")), minLong, Long, core_tests ) ;
equalityTest ( toLong(2.9), toLong(2), Long, core_tests ) ;
-- the binary value of the Float nearest to 12300000000
equalityTest ( toLong(12300000000.0), toLong("12300000256"), Long, core_tests ) ;
-- the largest Float below 2^63, and -2^63
equalityTest ( toLong(9223371500000000000.0), toLong("9223371487098961920"), Long, core_tests ) ;
equalityTest ( toLong(toFloat(minLong)), minLong, Long, core_tests ) ;
