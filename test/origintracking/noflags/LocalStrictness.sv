-- The note of an attachNote is pasted into each origin context under it, so local strictness
-- (see LocalStrictness.sv in silver:compiler:modification:let_fix:java) mustn't inline a let
-- that a note uses: here, that would run genInt() each time the lambda constructs a node, so
-- the two nodes would get different notes.
function noteInLambda
[Nat] ::= dummy::Integer
{
  return
    let x::Integer = genInt() in
      let f::(Nat ::= Integer) = attachNote dbgNote(toString(x)) on (\ i::Integer -> z()) end
      in map(f, [1, 2])
      end
    end;
}

equalityTest(
  case noteInLambda(0) of
  | [a, b] -> getOriginNotesString(a) != "" && getOriginNotesString(a) == getOriginNotesString(b)
  | _ -> false
  end,
  true, Boolean, oitests);
