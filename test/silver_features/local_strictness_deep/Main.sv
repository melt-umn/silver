grammar local_strictness_deep;

-- Local strictness (LocalStrictness.sv in silver:compiler:modification:let_fix:java) inlines a
-- let that's used once, which moves its right-hand side from its own thunk to where it's used.
-- Here s's use is 18 thunks deep (the lazy arguments of ++), so inlining s would nest the 18
-- thunks of its right-hand side that much more deeply, in the 90 thunks around the let. javac
-- names each nested anonymous class after the ones around it, and the class file's name would be
-- longer than most file systems allow (255 bytes). So local strictness doesn't inline uses that
-- are nested too deeply (see localInlineMaxDepth).
-- This is a grammar of its own, built apart from silver_features, since if this breaks, its Java
-- doesn't compile.

imports silver:testing;

mainTestSuite local_strictness_deep_tests;

fun lsDeep String ::= y::String =
  y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (let s::String = y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y)))))))))))))))))) in y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (y ++ (s)))))))))))))))))) end))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))))));

equalityTest(length(lsDeep("a")), 127, Integer, local_strictness_deep_tests);
