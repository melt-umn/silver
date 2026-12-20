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
  -- The statements hoisted out of our body.
  local bodyStmts :: String = fst(snd(scope));
  -- The Java locals our body needs: the bindings we keep, and those hoisted out of the body.
  local decls :: String = implode("", map(renderLocalBinding, fst(scope))) ++ bodyStmts;
  local result :: String = snd(snd(scope));
  -- Whether decls is empty. (Not `decls == ""`, which would flatten decls.)
  local noDecls :: Boolean = null(fst(scope)) && length(bodyStmts) == 0;
  -- Whether our Java may leave our closure for the method around us: in return position if it's
  -- small (see localInlineMaxChars), and anywhere else only if it has no declarations and is
  -- much smaller (see localInPlaceMaxChars), since a method can have any number of such lets.
  local small :: Boolean = javaMethodLength(decls) + javaMethodLength(result) <= localInlineMaxChars;
  local inPlace :: Boolean = noDecls && javaMethodLength(result) <= localInPlaceMaxChars;
  -- This has the same Java type as closureExpr.eval().
  local resultExpr :: String = s"((${ty})(${result}))";

  -- We need to declare locals, so we have no choice but to create a thunk object so we can declare these things.
  local closureExpr :: String = wrapThunkStmtsText(decls, result, ty);

  top.translation = if inPlace then resultExpr else s"${closureExpr}.eval()";

  -- A new thunk of our result has a method of its own, however big it is.
  top.lazyTranslation =
    if !top.frame.lazyApplication then top.translation
    else if noDecls then wrapThunkText(result, ty)
    else closureExpr;

  -- In return position, our locals can be declared before the return, without a closure.
  -- (If inPlace, this is the same as our translation.)
  top.hoistedTranslation = if small then just((decls, resultExpr)) else nothing();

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
