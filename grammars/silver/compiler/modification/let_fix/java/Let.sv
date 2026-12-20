grammar silver:compiler:modification:let_fix:java;

import silver:compiler:modification:let_fix;

import silver:compiler:definition:core;
import silver:compiler:definition:env;
import silver:compiler:definition:type;
import silver:compiler:definition:type:syntax;
import silver:compiler:analysis:typechecking:core;
import silver:compiler:definition:flow:env only lexicalLocalUses;

import silver:compiler:translation:java:core;
import silver:compiler:translation:java:type;

aspect production letp
top::Expr ::= la::AssignExpr  e::Expr
{
  local ty :: String = top.finalType.transType;

  -- See LocalStrictness.sv. A let in our body (in return position) hoists its declarations
  -- into ours.
  local scope :: ([LocalBinding], (String, String)) =
    bindScope(true, e.lexicalLocalUses, la.localBindings, scopeBody(e.hoistedTranslation, e.translation));
  -- The Java locals our body needs: the bindings we keep, and those hoisted out of the body.
  local decls :: String = implode("", map(renderLocalBinding, fst(scope))) ++ fst(snd(scope));
  local result :: String = snd(snd(scope));
  -- Whether decls is empty. (Not `decls == ""`, which would flatten decls.)
  local noDecls :: Boolean = null(fst(scope)) && !e.hoistedTranslation.isJust;
  -- This has the same Java type as closureExpr.eval().
  local resultExpr :: String = s"((${ty})(${result}))";

  -- We need to declare locals, so we have no choice but to create a thunk object so we can declare these things.
  local closureExpr :: String =
    s"new common.Thunk<${ty}>(new common.Thunk.Evaluable<${ty}>() { public final ${ty} eval() { ${decls} return ${result}; } })";
    --TODO: java lambdas are bugged
    --s"new common.Thunk<${ty}>(() -> { ${decls} return ${result};\n})";

  top.translation = if noDecls then resultExpr else s"${closureExpr}.eval()";

  top.lazyTranslation =
    if !top.frame.lazyApplication then top.translation
    else if noDecls then wrapThunkText(result, ty)
    else closureExpr;

  -- In return position, our locals can be declared before the return, without a closure.
  top.hoistedTranslation = if noDecls then nothing() else just((decls, resultExpr));

  propagate initTransDecSites;
}

attribute initTransDecSites occurs on AssignExpr;
propagate initTransDecSites on AssignExpr;

fun makeLocalValueName String ::= s::String = "__SV_LOCAL_" ++ makeIdName(s);

aspect production assignExpr
top::AssignExpr ::= id::Name '::' t::TypeExpr '=' e::Expr
{
  -- We must use `finalSubst` in translation.
  -- "let abuse" means type variables can appear in `t`.
  local finalTy :: Type = performSubstitution(t.typerep, top.finalSubst);
  top.localBindings <- [localBinding(fName, e.translation, finalTy.transType, "")];
}

fun makeSpecialLocalBinding String ::= fn::String  et::String  ty::String =
  s"final common.Thunk<${ty}> ${makeLocalValueName(fn)} = ${wrapThunkText(et, ty)};\n";

aspect production lexicalLocalReference
top::Expr ::= @q::QName  _ _ _
{
  top.translation = makeLocalValueName(q.lookupValue.fullName) ++ ".eval()";

  top.lazyTranslation = 
    if !top.frame.lazyApplication then top.translation
    else makeLocalValueName(q.lookupValue.fullName);
  
  top.initTransDecSites := "";
}
