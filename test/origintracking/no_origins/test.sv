imports ot_common;

mainTestSuite oitests;

global three :: Nat = s(s(s(z())));
global four :: Nat = three.plusOne;
global five :: Nat = four.plusOne;
global two :: Nat = three.minusOne;

equalityTest(identityHashCode(three), identityHashCode(three), Integer, oitests);

equalityTest(
	getOriginInfo(three).isJust,
	false, Boolean, oitests);

equalityTest(
	getOriginInfo(four).isJust,
	false, Boolean, oitests);

equalityTest(
	getOriginInfo(five).isJust,
	false, Boolean, oitests);

equalityTest(
	getOriginInfo(two).isJust,
	false, Boolean, oitests);

global reflectedThree :: AST = reflect(three);

equalityTest(
	getOriginInfo(reflectedThree).isJust,
	false, Boolean, oitests);

global reifiedThree :: Nat = reify(reflectedThree).fromRight;

equalityTest(
	getOriginInfo(reifiedThree).isJust,
	false, Boolean, oitests);

-- -- --

equalityTest(
	getOriginInfo(cstParse("  foo  ", "<inline>").parseTree).isJust,
	false, Boolean, oitests);

equalityTest(
	getParsedOriginLocation(cstParse("  foo  ", "<inline>").parseTree).isJust,
	false, Boolean, oitests);

-- Without origins, notes are never emitted, so the Java never refers to x, though
-- lexicalLocalUses lists x's use in the note. Local strictness (LocalStrictness.sv in
-- silver:compiler:modification:let_fix:java) drops a local the Java never refers to.
function lsNoteOnly
Nat ::= dummy::Integer
{
  return let x::Integer = genInt() in attachNote dbgNote(toString(x)) on s(z()) end end;
}
equalityTest(case lsNoteOnly(0) of s(z()) -> true | _ -> false end, true, Boolean, oitests);
