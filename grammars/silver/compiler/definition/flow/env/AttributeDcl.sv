grammar silver:compiler:definition:flow:env;

import silver:compiler:definition:type:syntax;

-- A flow vertex can name a translation attribute that is not in scope where it is checked (see
-- isTranslationAttrIn).
aspect production attributeDclTrans
top::AGDcl ::= 'translation' 'attribute' a::Name tl::BracketedOptTypeExprs '::' te::TypeExpr ';'
{
  top.flowDefs <- [transAttrFlowDef(fName)];
}
