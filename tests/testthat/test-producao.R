# A produção, só da NF-e: o ambiente pedido no argumento e o tpAmb do XML têm de concordar, o endereço sai da Relação
# de Serviços Web de produção, e os outros documentos continuam só na homologação. Sem rede: o httr2 devolve respostas
# montadas à mão com a estrutura das de homologação, trocado o tpAmb para 1.
CERTIFICADO_DA_PRODUCAO = test_path("certificados", "pessoa_juridica.pfx")
CHAVE_DA_NOTA_DO_CE_EM_PRODUCAO = "23261012ABC34501DE35550020000000421876543213"
# O cancelamento pede o certificado do emitente: a chave do CE com o CNPJ fictício do certificado de teste (o dígito
# calculado à parte, pelo módulo 11 do MOC).
CHAVE_DO_CANCELAMENTO_NO_CE = "23261011222333000181550010000010011123456784"

nota_do_ce_em_producao = function() {
  assinada = xml_assinar(system.file("exemplos", "nfe_ce_simples_cpf.xml", package = "RNFe"), CERTIFICADO_DA_PRODUCAO,
                         "teste")
  sub("<tpAmb>2</tpAmb>", "<tpAmb>1</tpAmb>", assinada, fixed = TRUE)
}

resposta_de_producao = function(servico, retorno) {
  texto = paste0('<?xml version="1.0" encoding="utf-8"?><soap:Envelope xmlns:soap="http://www.w3.org/2003/05/soap-envelope">',
                 '<soap:Body><nfeResultMsg xmlns="http://www.portalfiscal.inf.br/nfe/wsdl/', servico, '">', retorno,
                 "</nfeResultMsg></soap:Body></soap:Envelope>")
  httr2::response(status_code = 200, headers = "Content-Type: application/soap+xml; charset=utf-8", body = charToRaw(texto))
}

test_that("em produ\u00e7\u00e3o s\u00f3 a NF-e passa da confer\u00eancia do ambiente; os outros documentos param antes de conectar", {
  expect_error(sefaz_status("CE", "qualquer.pfx", "senha", ambiente = "producao", documento = "NFC-e"), "homologa\u00e7\u00e3o")
  expect_error(sefaz_status("CE", "qualquer.pfx", "senha", ambiente = "producao", documento = "CT-e"), "homologa\u00e7\u00e3o")
  expect_error(sefaz_status("CE", "qualquer.pfx", "senha", ambiente = "producao", documento = "MDF-e"), "homologa\u00e7\u00e3o")
  expect_error(sefaz_mdfe_nao_encerrados("11222333000181", "qualquer.pfx", "senha", ambiente = "producao"), "homologa\u00e7\u00e3o")
  expect_error(nfse_situacao("qualquer", "qualquer.pfx", "senha", ambiente = "producao"), "homologa\u00e7\u00e3o")
  expect_error(sefaz_status("CE", "qualquer.pfx", "senha", ambiente = "teste"), "ambiente = ")
  expect_error(sefaz_status("CE", "qualquer.pfx", "senha", ambiente = c("homologacao", "producao")), "ambiente = ")
  # A NF-e passa e para só no certificado, que não existe.
  expect_error(sefaz_status("CE", "nao_existe.pfx", "senha", ambiente = "producao"), "n\u00e3o encontrado")
  expect_error(sefaz_situacao(CHAVE_DA_NOTA_DO_CE_EM_PRODUCAO, "nao_existe.pfx", "senha", ambiente = "producao"),
               "n\u00e3o encontrado")
})

test_that("a nota de um ambiente n\u00e3o vai ao outro, e a NFC-e n\u00e3o vai \u00e0 produ\u00e7\u00e3o", {
  skip_if_not_installed("openssl")
  de_producao = nota_do_ce_em_producao()
  expect_true(is.na(notas_para_autorizar(de_producao, "producao")$linhas$problema))
  expect_match(notas_para_autorizar(de_producao, "homologacao")$linhas$problema, "tpAmb 1")
  de_homologacao = sub("<tpAmb>1</tpAmb>", "<tpAmb>2</tpAmb>", de_producao, fixed = TRUE)
  expect_match(notas_para_autorizar(de_homologacao, "producao")$linhas$problema, "tpAmb 2")
  nfce = xml_assinar(system.file("exemplos", "nfce_ce_contingencia.xml", package = "RNFe"), CERTIFICADO_DA_PRODUCAO, "teste")
  nfce = sub("<tpAmb>2</tpAmb>", "<tpAmb>1</tpAmb>", nfce, fixed = TRUE)
  expect_match(notas_para_autorizar(nfce, "producao")$linhas$problema, "NFC-e s\u00f3 no ambiente de homologa\u00e7\u00e3o")
})

test_that("o status em produ\u00e7\u00e3o vai ao endere\u00e7o de produ\u00e7\u00e3o da SVRS, e a resposta de homologa\u00e7\u00e3o vira problema", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  resposta = paste0('<retConsStatServ versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe"><tpAmb>1</tpAmb>',
                    "<verAplic>SVRS</verAplic><cStat>107</cStat><xMotivo>Servico em Operacao</xMotivo><cUF>23</cUF>",
                    "<dhRecbto>2026-12-01T10:00:00-03:00</dhRecbto><tMed>1</tMed></retConsStatServ>")
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    resposta_de_producao("NFeStatusServico4", resposta)
  })
  status = sefaz_status("CE", CERTIFICADO_DA_PRODUCAO, "teste", ambiente = "producao")
  expect_identical(status$ambiente, "producao")
  expect_identical(status$autorizador, "SVRS")
  expect_identical(status$situacao, 107L)
  expect_true(is.na(status$problema))
  expect_identical(pedidos[[1]]$url, "https://nfe.svrs.rs.gov.br/ws/NfeStatusServico/NfeStatusServico4.asmx")
  expect_match(rawToChar(pedidos[[1]]$body$data), "<tpAmb>1</tpAmb>", fixed = TRUE)
  httr2::local_mocked_responses(function(req) resposta_de_producao("NFeStatusServico4", sub("<tpAmb>1", "<tpAmb>2", resposta)))
  expect_identical(sefaz_status("CE", CERTIFICADO_DA_PRODUCAO, "teste", ambiente = "producao")$problema,
                   "a SEFAZ respondeu de outro ambiente")
})

test_that("a NF-e autorizada em produ\u00e7\u00e3o e o cancelamento dela, pelos endere\u00e7os de produ\u00e7\u00e3o", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  protocolo = paste0('<protNFe versao="4.00"><infProt><tpAmb>1</tpAmb><verAplic>SVRS</verAplic><chNFe>',
                     CHAVE_DA_NOTA_DO_CE_EM_PRODUCAO, "</chNFe><dhRecbto>2026-12-01T10:00:00-03:00</dhRecbto>",
                     "<nProt>323260000099999</nProt><digVal>Ywt9NO+1/P+62NVWMHZHTS3KiQM=</digVal><cStat>100</cStat>",
                     "<xMotivo>Autorizado o uso da NF-e</xMotivo></infProt></protNFe>")
  lote = paste0('<retEnviNFe versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe"><tpAmb>1</tpAmb>',
                "<verAplic>SVRS</verAplic><cStat>104</cStat><xMotivo>Lote processado</xMotivo><cUF>23</cUF>",
                "<dhRecbto>2026-12-01T10:00:00-03:00</dhRecbto>", protocolo, "</retEnviNFe>")
  evento = paste0('<retEnvEvento versao="1.00" xmlns="http://www.portalfiscal.inf.br/nfe"><idLote>1</idLote>',
                  "<tpAmb>1</tpAmb><verAplic>SVRS</verAplic><cOrgao>23</cOrgao><cStat>128</cStat>",
                  "<xMotivo>Lote de Evento Processado</xMotivo><retEvento versao=\"1.00\"><infEvento><tpAmb>1</tpAmb>",
                  "<verAplic>SVRS</verAplic><cOrgao>23</cOrgao><cStat>135</cStat>",
                  "<xMotivo>Evento registrado e vinculado a NF-e</xMotivo><chNFe>", CHAVE_DO_CANCELAMENTO_NO_CE,
                  "</chNFe><tpEvento>110111</tpEvento><nSeqEvento>1</nSeqEvento>",
                  "<dhRegEvento>2026-12-01T10:30:00-03:00</dhRegEvento><nProt>323260000054321</nProt></infEvento>",
                  "</retEvento></retEnvEvento>")
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    if (grepl("NfeAutorizacao", req$url)) {
      return(resposta_de_producao("NFeAutorizacao4", lote))
    }
    resposta_de_producao("NFeRecepcaoEvento4", evento)
  })
  autorizada = sefaz_autorizar(nota_do_ce_em_producao(), CERTIFICADO_DA_PRODUCAO, "teste", ambiente = "producao")
  expect_identical(autorizada$situacao, 100L)
  expect_identical(autorizada$protocolo, "323260000099999")
  expect_true(is.na(autorizada$problema))
  expect_identical(pedidos[[1]]$url, "https://nfe.svrs.rs.gov.br/ws/NfeAutorizacao/NFeAutorizacao4.asmx")
  cancelada = sefaz_cancelar(CHAVE_DO_CANCELAMENTO_NO_CE, autorizada$protocolo, "NOTA EMITIDA PARA TESTE EM PRODUCAO",
                             CERTIFICADO_DA_PRODUCAO, "teste", ambiente = "producao")
  expect_identical(cancelada$situacao, 135L)
  expect_true(is.na(cancelada$problema))
  expect_identical(pedidos[[2]]$url, "https://nfe.svrs.rs.gov.br/ws/recepcaoevento/recepcaoevento4.asmx")
  expect_match(rawToChar(pedidos[[2]]$body$data),
               paste0("<cOrgao>23</cOrgao><tpAmb>1</tpAmb>"), fixed = TRUE)
})
