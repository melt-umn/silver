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

-- An inherited attribute's value in `decorate ... with` becomes a common.Lazy, which rebinds
-- originCtx, so a let used once there mustn't be inlined into it: here, in a lambda, z() would
-- then get the origin context of the decoration's surroundings rather than the lambda call's,
-- and lose the note attached to the call.
nonterminal LSHolder with lsHolderInh, lsHolderSyn;
inherited attribute lsHolderInh :: Nat;
synthesized attribute lsHolderSyn :: Nat;
abstract production lsHolder
top::LSHolder ::=
{
  top.lsHolderSyn = top.lsHolderInh;
}

function inhInLambda
Nat ::= dummy::Integer
{
  local f::(Nat ::= Integer) =
    \ i::Integer -> let x::Nat = z() in (decorate lsHolder() with { lsHolderInh = x; }).lsHolderSyn end;
  return attachNote dbgNote("call") on f(0) end;
}

equalityTest(getOriginNotesString(inhInLambda(0)), "debug call", String, oitests);
