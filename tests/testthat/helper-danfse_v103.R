# As notas dos testes do DANFSe da NT 008 v1.03.01, feitas sobre a nota no leiaute 1.02 (helper-nfse_nt_009.R). As do
# Especial trocam o código de tributação nacional por um dos novos fatos geradores (os subitens 99.03, 99.04 e 99.05) e
# trazem os grupos do IBSCBS da DPS que o leiaute 1.02 tem para eles; o teste confere que passam no XSD.

# A locação de imóvel (99.03.01): o imóvel com o gLocacao e sete unidades (cinco aparecem, e o "(...)"), uma delas pelo
# endereço; o ajuste da base pela locação no IBSCBS da NFS-e.
nfse_especial_de_locacao = function() {
  unidades_do_imovel = character()
  for (numero_da_unidade in 1:7) {
    if (numero_da_unidade == 2) {
      unidades_do_imovel = c(unidades_do_imovel, paste0(
        "            <gUnidImob>\n              <inscImobFisc>0000000002</inscImobFisc>\n              <end>\n",
        "                <CEP>01001000</CEP>\n                <xLgr>RUA DO IMOVEL</xLgr>\n                <nro>10</nro>\n",
        "                <xCpl>SALA 2</xCpl>\n                <xBairro>CENTRO</xBairro>\n              </end>\n",
        "            </gUnidImob>\n"))
    } else {
      unidades_do_imovel = c(unidades_do_imovel, paste0(
        "            <gUnidImob>\n              <inscImobFisc>000000000", numero_da_unidade, "</inscImobFisc>\n",
        "              <cCIB>1000000", numero_da_unidade, "</cCIB>\n            </gUnidImob>\n"))
    }
  }
  texto = trocar_uma_vez(nfse_no_leiaute_da_nt_009(), "<cTribNac>010501</cTribNac>", "<cTribNac>990301</cTribNac>")
  texto = trocar_uma_vez(texto, "<xTribNac>Licenciamento ou cess\u00e3o de direito de uso de programas de computa\u00e7\u00e3o.</xTribNac>",
                         "<xTribNac>Loca\u00e7\u00e3o de bens im\u00f3veis.</xTribNac>")
  texto = trocar_uma_vez(texto, "<valores>\n        <vBC>1000.00</vBC>\n        <uf>",
                         "<valores>\n        <vBC>1000.00</vBC>\n        <vCalcAjusteBCLocImoveis>40.00</vCalcAjusteBCLocImoveis>\n        <uf>")
  trocar_uma_vez(texto, "          <cIndOp>100301</cIndOp>\n",
                 paste0("          <cIndOp>100301</cIndOp>\n          <imovel>\n            <cMun>3550308</cMun>\n",
                        "            <gLocacao>\n              <pCopropriedade>50.00</pCopropriedade>\n",
                        "              <vTotOper>2000.00</vTotOper>\n              <vDescIncondTot>100.00</vDescIncondTot>\n",
                        "              <vDescCondTot>50.00</vDescCondTot>\n              <dVencOrig>2026-11-10</dVencOrig>\n",
                        "            </gLocacao>\n", paste(unidades_do_imovel, collapse = ""), "          </imovel>\n"))
}

# A operação com bens móveis (99.04.01): doze bens (dez aparecem, e o "(...)").
nfse_especial_de_bens_moveis = function() {
  bens_moveis = character()
  for (numero_do_bem in 1:12) {
    bens_moveis = c(bens_moveis, paste0(
      "          <bensMoveis>\n            <cNCMBemMovel>8471", sprintf("%04d", numero_do_bem), "</cNCMBemMovel>\n",
      "            <xNCMBemMovel>BEM MOVEL DE TESTE ", numero_do_bem, "</xNCMBemMovel>\n",
      "            <qtdNCMBemMovel>", numero_do_bem, "</qtdNCMBemMovel>\n          </bensMoveis>\n"))
  }
  texto = trocar_uma_vez(nfse_no_leiaute_da_nt_009(), "<cTribNac>010501</cTribNac>", "<cTribNac>990401</cTribNac>")
  trocar_uma_vez(texto, "          <cIndOp>100301</cIndOp>\n",
                 paste0("          <cIndOp>100301</cIndOp>\n", paste(bens_moveis, collapse = "")))
}

# A operação de condomínio (99.05.01): duas cobranças e um desconto.
nfse_especial_de_condominio = function() {
  texto = trocar_uma_vez(nfse_no_leiaute_da_nt_009(), "<cTribNac>010501</cTribNac>", "<cTribNac>990501</cTribNac>")
  trocar_uma_vez(texto, "          <cIndOp>100301</cIndOp>\n",
                 paste0("          <cIndOp>100301</cIndOp>\n          <condominios>\n            <dVencOrig>2026-11-05</dVencOrig>\n",
                        "            <gCobranca>\n              <tpCobranca>01</tpCobranca>\n",
                        "              <xTpCobranca>TAXA DO MES</xTpCobranca>\n              <vCobranca>800.00</vCobranca>\n",
                        "            </gCobranca>\n            <gCobranca>\n              <tpCobranca>05</tpCobranca>\n",
                        "              <vCobranca>200.00</vCobranca>\n            </gCobranca>\n",
                        "            <gDesconto>\n              <tpDesconto>2</tpDesconto>\n",
                        "              <xTpDesconto>PONTUALIDADE</xTpDesconto>\n              <vDesconto>30.00</vDesconto>\n",
                        "            </gDesconto>\n          </condominios>\n"))
}

# A locação que não cabe inteira na página única (o item 2.2 da NT 008): o prestador do Simples Nacional, um
# destinatário e um intermediário com endereço, a descrição e o xInfComp nos 2000 caracteres do leiaute, e as
# cobranças e os descontos do condomínio no mesmo IBSCBS.
nfse_especial_que_nao_cabe_inteira = function() {
  cobrancas = character()
  for (numero_da_cobranca in 1:6) {
    cobrancas = c(cobrancas, paste0(
      "            <gCobranca>\n              <tpCobranca>01</tpCobranca>\n",
      "              <xTpCobranca>COBRANCA ", numero_da_cobranca, "</xTpCobranca>\n",
      "              <vCobranca>10.00</vCobranca>\n            </gCobranca>\n"))
  }
  descontos = character()
  for (numero_do_desconto in 1:6) {
    descontos = c(descontos, paste0(
      "            <gDesconto>\n              <tpDesconto>2</tpDesconto>\n",
      "              <xTpDesconto>DESCONTO ", numero_do_desconto, "</xTpDesconto>\n",
      "              <vDesconto>1.00</vDesconto>\n            </gDesconto>\n"))
  }
  endereco = paste0("          <end>\n            <endNac>\n              <cMun>3304557</cMun>\n",
                    "              <CEP>20010000</CEP>\n            </endNac>\n            <xLgr>RUA DE TESTE</xLgr>\n",
                    "            <nro>1</nro>\n            <xBairro>CENTRO</xBairro>\n          </end>\n")
  texto = trocar_uma_vez(nfse_especial_de_locacao(), "<opSimpNac>1</opSimpNac>",
                         "<opSimpNac>3</opSimpNac>\n            <regApTribSN>1</regApTribSN>")
  texto = trocar_uma_vez(texto, "        <indDest>0</indDest>\n",
                         paste0("        <indDest>1</indDest>\n        <dest>\n          <CNPJ>11444777000161</CNPJ>\n",
                                "          <xNome>DESTINATARIO DE TESTE</xNome>\n", endereco, "        </dest>\n",
                                "        <interm>\n          <CPF>12345678909</CPF>\n",
                                "          <xNome>INTERMEDIARIO DE TESTE</xNome>\n", endereco, "        </interm>\n"))
  texto = trocar_uma_vez(texto, "<xDescServ>LICENCA DE USO DE SOFTWARE DE TESTE</xDescServ>",
                         paste0("<xDescServ>", trimws(strrep("DESCRICAO ", 199)), "</xDescServ>"))
  texto = trocar_uma_vez(texto, "<xInfComp>NFS-E DE TESTE DO PACOTE RNFE - SEM VALOR FISCAL</xInfComp>",
                         paste0("<xInfComp>", trimws(strrep("INFORMACAO ", 180)), "</xInfComp>"))
  trocar_uma_vez(texto, "          </imovel>\n",
                 paste0("          </imovel>\n          <condominios>\n            <dVencOrig>2026-11-05</dVencOrig>\n",
                        paste(cobrancas, collapse = ""), paste(descontos, collapse = ""), "          </condominios>\n"))
}

# O prestador do Simples Nacional (opSimpNac 3, ME/EPP) com a alíquota do Simples na linha dos tributos (o pTotTribSN),
# no leiaute 1.02.
nfse_do_simples_nacional = function() {
  texto = trocar_uma_vez(nfse_no_leiaute_da_nt_009(), "<opSimpNac>1</opSimpNac>",
                         "<opSimpNac>3</opSimpNac>\n            <regApTribSN>1</regApTribSN>")
  trocar_uma_vez(texto, paste0("<pTotTrib>\n                <pTotTribFed>10.00</pTotTribFed>\n",
                               "                <pTotTribEst>0.00</pTotTribEst>\n                <pTotTribMun>2.00</pTotTribMun>\n",
                               "              </pTotTrib>"),
                 "<pTotTribSN>6.00</pTotTribSN>")
}

# A mesma nota com os campos do Simples Nacional da NT 008 v1.03 que o leiaute 1.02 ainda não tem (o regApIBSCBSSN, o
# cAtvSN, o vReceitaBrutaSN e o gTribSN), nos caminhos que a NT dá. Não passa no XSD 1.02, de propósito.
nfse_do_simples_nacional_com_os_campos_da_v103 = function() {
  texto = trocar_uma_vez(nfse_do_simples_nacional(), "<regApTribSN>1</regApTribSN>",
                         "<regApTribSN>1</regApTribSN>\n            <regApIBSCBSSN>2</regApIBSCBSSN>")
  texto = trocar_uma_vez(texto, "<cTribNac>010501</cTribNac>", "<cTribNac>010501</cTribNac>\n            <cAtvSN>123</cAtvSN>")
  texto = trocar_uma_vez(texto, "<valores>\n        <vBC>1000.00</vBC>\n        <uf>",
                         "<valores>\n        <vReceitaBrutaSN>360000.00</vReceitaBrutaSN>\n        <vBC>1000.00</vBC>\n        <uf>")
  trocar_uma_vez(texto, "        <gCBS>\n          <vCBS>9.00</vCBS>\n        </gCBS>\n",
                 paste0("        <gCBS>\n          <vCBS>9.00</vCBS>\n        </gCBS>\n        <gTribSN>\n",
                        "          <pIBSSN>0.15</pIBSSN>\n          <vIBSSN>1.50</vIBSSN>\n          <pCBSSN>0.85</pCBSSN>\n",
                        "          <vCBSSN>8.50</vCBSSN>\n        </gTribSN>\n"))
}
