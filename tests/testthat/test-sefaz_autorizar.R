# Sem rede: o httr2 devolve respostas montadas à mão com a estrutura das da SVRS de homologação (05/11/2026, quando o
# RNFe autorizou, corrigiu, manifestou e cancelou NF-e de teste por lá), com os dados fictícios dos exemplos.
CERTIFICADO_DA_AUTORIZACAO = test_path("certificados", "pessoa_juridica.pfx")
CHAVE_DA_NOTA_DO_CE = "23261012ABC34501DE35550020000000421876543213"

nota_assinada_do_ce = function() {
  xml_assinar(system.file("exemplos", "nfe_ce_simples_cpf.xml", package = "RNFe"), CERTIFICADO_DA_AUTORIZACAO, "teste")
}

protocolo_da_nota = function(situacao, motivo, chave = CHAVE_DA_NOTA_DO_CE, digest = "Ywt9NO+1/P+62NVWMHZHTS3KiQM=") {
  paste0('<protNFe versao="4.00"><infProt><tpAmb>2</tpAmb><verAplic>SVRS202611051200</verAplic><chNFe>', chave,
         "</chNFe><dhRecbto>2026-10-20T15:46:00-03:00</dhRecbto><nProt>323260000099999</nProt>",
         "<digVal>", digest, "</digVal><cStat>", situacao, "</cStat><xMotivo>", motivo,
         "</xMotivo></infProt></protNFe>")
}

# O DigestValue da assinatura: o digVal que a SEFAZ guarda da nota.
digest_da_assinatura = function(assinada) {
  xml2::xml_text(xml2::xml_find_first(xml2::read_xml(assinada), "//*[local-name()='DigestValue']"))
}

retorno_da_consulta = function(situacao, motivo, conteudo = "") {
  paste0('<retConsSitNFe versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe"><tpAmb>2</tpAmb>',
         "<verAplic>SVRS202611051200</verAplic><cStat>", situacao, "</cStat><xMotivo>", motivo, "</xMotivo><cUF>23</cUF>",
         "<dhRecbto>2026-10-20T15:50:00-03:00</dhRecbto><chNFe>", CHAVE_DA_NOTA_DO_CE, "</chNFe>", conteudo,
         "</retConsSitNFe>")
}

e_a_consulta = function(req) {
  grepl("NFeConsultaProtocolo4", req$body$content_type, fixed = TRUE)
}

# Uma chave com o mesmo número e outro código numérico: a da nota que já estaria na SEFAZ.
OUTRA_CHAVE_DO_MESMO_NUMERO = paste0(substr(CHAVE_DA_NOTA_DO_CE, 1, 35), "12345678", "0")

resposta_da_sefaz = function(servico, retorno) {
  texto = paste0('<?xml version="1.0" encoding="utf-8"?><soap:Envelope xmlns:soap="http://www.w3.org/2003/05/soap-envelope">',
                 '<soap:Body><nfeResultMsg xmlns="http://www.portalfiscal.inf.br/nfe/wsdl/', servico, '">', retorno,
                 "</nfeResultMsg></soap:Body></soap:Envelope>")
  httr2::response(status_code = 200, headers = "Content-Type: application/soap+xml; charset=utf-8", body = charToRaw(texto))
}

retorno_do_lote = function(situacao, motivo, conteudo) {
  paste0('<retEnviNFe versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe"><tpAmb>2</tpAmb>',
         "<verAplic>SVRS202611051200</verAplic><cStat>", situacao, "</cStat><xMotivo>", motivo,
         "</xMotivo><cUF>23</cUF><dhRecbto>2026-10-20T15:46:00-03:00</dhRecbto>", conteudo, "</retEnviNFe>")
}

test_that("o ambiente desconhecido \u00e9 recusado, e a nota de produ\u00e7\u00e3o ou sem assinatura n\u00e3o vai \u00e0 homologa\u00e7\u00e3o", {
  expect_error(sefaz_autorizar("nota.xml", "qualquer.pfx", "senha", ambiente = "teste"), "ambiente = ")
  de_producao = sub("<tpAmb>2</tpAmb>", "<tpAmb>1</tpAmb>", nota_assinada_do_ce(), fixed = TRUE)
  expect_match(notas_para_autorizar(de_producao, "homologacao")$linhas$problema, "tpAmb 1")
  sem_assinatura = paste(readLines(system.file("exemplos", "nfe_ce_simples_cpf.xml", package = "RNFe"), encoding = "UTF-8"),
                         collapse = "\n")
  sem_assinatura = sub("(?s)<Signature.*</Signature>", "", sem_assinatura, perl = TRUE)
  expect_match(notas_para_autorizar(sem_assinatura, "homologacao")$linhas$problema, "assinada")
  expect_match(notas_para_autorizar("nao_existe.xml", "homologacao")$linhas$problema, "n\u00e3o encontrado")
})

test_that("a nota autorizada: o lote s\u00edncrono que vai, o protocolo e o nfeProc que o nfe_ler l\u00ea", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado",
                                                         protocolo_da_nota(100, "Autorizado o uso da NF-e")))
  })
  resposta = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(resposta$chave, CHAVE_DA_NOTA_DO_CE)
  expect_identical(resposta$autorizador, "SVRS")
  expect_identical(resposta$situacao_lote, 104L)
  expect_identical(resposta$situacao, 100L)
  expect_identical(resposta$protocolo, "323260000099999")
  expect_true(is.na(resposta$problema))
  expect_identical(attr(resposta$autorizacao, "tzone"), "America/Sao_Paulo")
  corpo = rawToChar(pedidos[[1]]$body$data)
  expect_match(corpo, '<enviNFe xmlns="http://www.portalfiscal.inf.br/nfe" versao="4.00"><idLote>[0-9]{15}</idLote><indSinc>1</indSinc><NFe xmlns="http://www.portalfiscal.inf.br/nfe">')
  expect_match(pedidos[[1]]$body$content_type, "NFeAutorizacao4/nfeAutorizacaoLote", fixed = TRUE)
  expect_match(pedidos[[1]]$url, "NfeAutorizacao")
  # O nfeProc: a nota como foi e o protocolo; o nfe_ler lê a situação.
  lida = nfe_ler(resposta$xml_autorizado)
  expect_identical(lida$notas$chave, CHAVE_DA_NOTA_DO_CE)
  expect_identical(lida$notas$situacao, 100L)
  expect_identical(lida$notas$protocolo, "323260000099999")
})

test_that("o lote processado depois: o recibo \u00e9 consultado at\u00e9 vir o protocolo", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE, esperar_antes_do_recibo = function() NULL)
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    if (length(pedidos) == 1) {
      return(resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(103, "Lote recebido com sucesso",
                                                                  "<infRec><nRec>231000000012345</nRec><tMed>1</tMed></infRec>")))
    }
    if (length(pedidos) == 2) {
      return(resposta_da_sefaz("NFeRetAutorizacao4", paste0(
        '<retConsReciNFe versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe"><tpAmb>2</tpAmb><verAplic>SVRS</verAplic>',
        "<nRec>231000000012345</nRec><cStat>105</cStat><xMotivo>Lote em processamento</xMotivo><cUF>23</cUF></retConsReciNFe>")))
    }
    resposta_da_sefaz("NFeRetAutorizacao4", paste0(
      '<retConsReciNFe versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe"><tpAmb>2</tpAmb><verAplic>SVRS</verAplic>',
      "<nRec>231000000012345</nRec><cStat>104</cStat><xMotivo>Lote processado</xMotivo><cUF>23</cUF>",
      protocolo_da_nota(100, "Autorizado o uso da NF-e"), "</retConsReciNFe>"))
  })
  resposta = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_length(pedidos, 3)
  expect_identical(resposta$recibo, "231000000012345")
  expect_identical(resposta$situacao, 100L)
  expect_match(rawToChar(pedidos[[2]]$body$data), "<consReciNFe xmlns=\"http://www.portalfiscal.inf.br/nfe\" versao=\"4.00\"><tpAmb>2</tpAmb><nRec>231000000012345</nRec></consReciNFe>", fixed = TRUE)
  expect_match(pedidos[[2]]$body$content_type, "NFeRetAutorizacao4/nfeRetAutorizacaoLote", fixed = TRUE)
})

test_that("a rejei\u00e7\u00e3o n\u00e3o tem nfeProc, e o protocolo de outra chave n\u00e3o vale", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  httr2::local_mocked_responses(function(req) {
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado",
                                                         protocolo_da_nota(434, "Rejeicao: NF-e sem indicativo do intermediador")))
  })
  rejeitada = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(rejeitada$situacao, 434L)
  expect_true(is.na(rejeitada$xml_autorizado))
  httr2::local_mocked_responses(function(req) {
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado", protocolo_da_nota(
      100, "Autorizado o uso da NF-e", chave = "35261011222333000181550010000010011123456785")))
  })
  de_outra = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_match(de_outra$problema, "outra chave")
  expect_true(is.na(de_outra$situacao))
})

test_that("a nota denegada tem o nfeProc com o protocolo da denega\u00e7\u00e3o (o item 5.1.6 do MOC)", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  httr2::local_mocked_responses(function(req) {
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado",
                                                         protocolo_da_nota(302, "Uso Denegado: Irregularidade fiscal do destinatario")))
  })
  denegada = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(denegada$situacao, 302L)
  expect_match(denegada$xml_autorizado, "<cStat>302</cStat>", fixed = TRUE)
  expect_identical(nfe_ler(denegada$xml_autorizado)$notas$situacao, 302L)
})

test_that("o recibo que volta sem o lote (106) n\u00e3o \u00e9 consultado de novo: a nota vai \u00e0 consulta pela chave", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE, esperar_antes_do_recibo = function() NULL)
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(217, "Rejeicao: NF-e nao consta na base de dados da SEFAZ")))
    }
    if (length(pedidos) == 1) {
      return(resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(103, "Lote recebido com sucesso",
                                                                  "<infRec><nRec>231000000012345</nRec><tMed>1</tMed></infRec>")))
    }
    resposta_da_sefaz("NFeRetAutorizacao4", paste0(
      '<retConsReciNFe versao="4.00" xmlns="http://www.portalfiscal.inf.br/nfe"><tpAmb>2</tpAmb><verAplic>SVRS</verAplic>',
      "<nRec>231000000012345</nRec><cStat>106</cStat><xMotivo>Lote nao localizado</xMotivo><cUF>23</cUF></retConsReciNFe>"))
  })
  resposta = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_length(pedidos, 3)
  expect_true(e_a_consulta(pedidos[[3]]))
  expect_identical(resposta$situacao_lote, 106L)
  expect_match(resposta$problema, "^a consulta do recibo voltou 106 .*a SEFAZ ainda n\u00e3o tem esta chave \\(217\\)")
})

test_that("o lote recusado inteiro vai para o problema da nota", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  httr2::local_mocked_responses(function(req) {
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(656, "Rejeicao: Consumo Indevido", ""))
  })
  resposta = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(resposta$situacao_lote, 656L)
  expect_true(is.na(resposta$situacao))
  expect_match(resposta$problema, "recusou o lote \\(656, Rejeicao: Consumo Indevido\\)")
})

test_that("sem o endere\u00e7o da consulta do recibo, a nota fica com o problema e as outras seguem", {
  linhas = data.frame(uf = "XX", modelo = "55", chave = CHAVE_DA_NOTA_DO_CE, recibo = "123456789012345",
                      situacao = NA_integer_, problema = NA_character_, situacao_lote = NA_integer_,
                      motivo_lote = NA_character_, sem_desfecho = FALSE)
  local_mocked_bindings(esperar_antes_do_recibo = function() NULL)
  consultadas = consultar_os_recibos(linhas, "<NFe/>", conexao = NULL, ambiente = "homologacao")
  expect_match(consultadas$problema, "consulta do recibo")
  # Sem o recibo, o resultado fica por saber: a nota vai à consulta pela chave.
  expect_true(consultadas$sem_desfecho)
})

test_that("204: a nota que j\u00e1 estava na SEFAZ \u00e9 esta (o mesmo digVal), e o protocolo vem da consulta pela chave", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  assinada = nota_assinada_do_ce()
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(100, "Autorizado o uso da NF-e", protocolo_da_nota(
        100, "Autorizado o uso da NF-e", digest = digest_da_assinatura(assinada)))))
    }
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado", protocolo_da_nota(
      204, "Rejeicao: Duplicidade de NF-e [nRec:231000000012345]")))
  })
  resposta = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_length(pedidos, 2)
  expect_match(rawToChar(pedidos[[2]]$body$data), paste0("<xServ>CONSULTAR</xServ><chNFe>", CHAVE_DA_NOTA_DO_CE, "</chNFe>"),
               fixed = TRUE)
  expect_identical(resposta$situacao, 100L)
  expect_identical(resposta$protocolo, "323260000099999")
  expect_true(resposta$recuperada)
  expect_true(is.na(resposta$problema))
  expect_false("sem_desfecho" %in% names(resposta))
  lida = nfe_ler(resposta$xml_autorizado)
  expect_identical(lida$notas$situacao, 100L)
  expect_identical(lida$notas$chave, CHAVE_DA_NOTA_DO_CE)
})

test_that("204 com outro digVal, ou sem a chave na SEFAZ (217), n\u00e3o d\u00e1 o nfeProc", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  assinada = nota_assinada_do_ce()
  outro_digest = "AAAAAAAAAAAAAAAAAAAAAAAAAAA="
  expect_false(identical(digest_da_assinatura(assinada), outro_digest))
  envio_com_204 = resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado", protocolo_da_nota(
    204, "Rejeicao: Duplicidade de NF-e")))
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(100, "Autorizado o uso da NF-e", protocolo_da_nota(
        100, "Autorizado o uso da NF-e", digest = outro_digest))))
    }
    envio_com_204
  })
  com_outro_conteudo = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(com_outro_conteudo$situacao, 204L)
  expect_false(com_outro_conteudo$recuperada)
  expect_true(is.na(com_outro_conteudo$xml_autorizado))
  expect_match(com_outro_conteudo$problema, "outro conte\u00fado")
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(217, "Rejeicao: NF-e nao consta na base de dados da SEFAZ")))
    }
    envio_com_204
  })
  sem_a_chave = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(sem_a_chave$situacao, 204L)
  # A consulta procura pela chave natural: 204 e depois 217 n\u00e3o combinam, e n\u00e3o provam outra chave.
  expect_match(sem_a_chave$problema, "n\u00e3o a acha (217): as duas respostas da SEFAZ n\u00e3o combinam", fixed = TRUE)
})

test_that("o XML alterado depois de assinado n\u00e3o \u00e9 recuperado, mesmo com o digVal da assinatura", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  assinada = nota_assinada_do_ce()
  digest_assinado = digest_da_assinatura(assinada)
  alterada = sub("<natOp>[^<]*</natOp>", "<natOp>ALTERADO</natOp>", assinada)
  expect_false(identical(alterada, assinada))
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(100, "Autorizado o uso da NF-e", protocolo_da_nota(
        100, "Autorizado o uso da NF-e", digest = digest_assinado))))
    }
    stop("Timeout was reached")
  })
  resposta = sefaz_autorizar(alterada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_false(resposta$recuperada)
  expect_true(is.na(resposta$situacao))
  expect_true(is.na(resposta$xml_autorizado))
  expect_match(resposta$problema, "alterado depois de assinado", fixed = TRUE)
})

test_that("a 635 (outra nota com o n\u00famero, em processamento) pede para esperar, sem consulta", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado", protocolo_da_nota(
      635, "Rejeicao: NF-e com mesmo numero e serie ja transmitida e aguardando processamento")))
  })
  resposta = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_length(pedidos, 1)
  expect_identical(resposta$situacao, 635L)
  expect_match(resposta$problema, "espere e consulte a chave", fixed = TRUE)
})

test_that("a mesma chave em duas linhas vai \u00e0 consulta uma vez s\u00f3", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  assinada = nota_assinada_do_ce()
  consultas = 0
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      consultas <<- consultas + 1
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(100, "Autorizado o uso da NF-e", protocolo_da_nota(
        100, "Autorizado o uso da NF-e", digest = digest_da_assinatura(assinada)))))
    }
    stop("Timeout was reached")
  })
  resposta = sefaz_autorizar(c(assinada, assinada), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(consultas, 1)
  expect_identical(resposta$situacao, c(100L, 100L))
  expect_identical(resposta$recuperada, c(TRUE, TRUE))
})

test_that("a outra chave vem no problema: a 539 do envio, sem consulta, e a 562 da consulta", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado", protocolo_da_nota(
      539, paste0("Rejeicao: Duplicidade de NF-e com diferenca na Chave de Acesso [chNFe:", OUTRA_CHAVE_DO_MESMO_NUMERO,
                  "][nRec:231000000012345]"))))
  })
  com_539 = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_length(pedidos, 1)
  expect_identical(com_539$situacao, 539L)
  expect_match(com_539$problema, paste0("outra chave (", OUTRA_CHAVE_DO_MESMO_NUMERO, ")"), fixed = TRUE)
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(562, paste0(
        "Rejeicao: Codigo Numerico informado na Chave de Acesso difere do Codigo Numerico da NF-e [chNFe:",
        OUTRA_CHAVE_DO_MESMO_NUMERO, "]"))))
    }
    resposta_da_sefaz("NFeAutorizacao4", retorno_do_lote(104, "Lote processado", protocolo_da_nota(
      204, "Rejeicao: Duplicidade de NF-e")))
  })
  com_562 = sefaz_autorizar(nota_assinada_do_ce(), CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_match(com_562$problema, paste0("(204, Rejeicao: Duplicidade de NF-e); a SEFAZ j\u00e1 tem uma nota com este",
                                        " n\u00famero e outra chave (", OUTRA_CHAVE_DO_MESMO_NUMERO, ")"), fixed = TRUE)
})

test_that("o envio sem resposta: a consulta pela chave acha a nota autorizada, ou diz que ela pode ir de novo", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  assinada = nota_assinada_do_ce()
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(100, "Autorizado o uso da NF-e", protocolo_da_nota(
        100, "Autorizado o uso da NF-e", digest = digest_da_assinatura(assinada)))))
    }
    stop("Timeout was reached")
  })
  autorizada = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_true(is.na(autorizada$situacao_lote))
  expect_identical(autorizada$situacao, 100L)
  expect_true(autorizada$recuperada)
  expect_true(is.na(autorizada$problema))
  expect_identical(nfe_ler(autorizada$xml_autorizado)$notas$protocolo, "323260000099999")
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(217, "Rejeicao: NF-e nao consta na base de dados da SEFAZ")))
    }
    stop("Timeout was reached")
  })
  nao_foi = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_true(is.na(nao_foi$situacao))
  expect_false(nao_foi$recuperada)
  expect_match(nao_foi$problema, "^sem resposta da SEFAZ: Timeout was reached; a SEFAZ ainda n\u00e3o tem esta chave \\(217\\)")
  expect_match(nao_foi$problema, "mande de novo este mesmo XML, nunca outro n\u00famero", fixed = TRUE)
  pedidos = list()
  httr2::local_mocked_responses(function(req) {
    pedidos[[length(pedidos) + 1]] <<- req
    stop("Timeout was reached")
  })
  sem_nada = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_length(pedidos, 2)
  expect_match(sem_nada$problema, "a consulta pela chave n\u00e3o deu resposta (sem resposta da SEFAZ", fixed = TRUE)
})

test_that("a nota recuperada que foi cancelada depois tem o nfeProc da autoriza\u00e7\u00e3o e a situa\u00e7\u00e3o de hoje", {
  skip_if_not_installed("httr2")
  skip_if_not_installed("openssl")
  local_mocked_bindings(usar_processo_separado = function() FALSE)
  assinada = nota_assinada_do_ce()
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(101, "Cancelamento de NF-e homologado", protocolo_da_nota(
        100, "Autorizado o uso da NF-e", digest = digest_da_assinatura(assinada)))))
    }
    httr2::response(status_code = 503, body = charToRaw("Service Unavailable"))
  })
  resposta = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(resposta$situacao, 101L)
  expect_identical(resposta$motivo, "Cancelamento de NF-e homologado")
  expect_identical(resposta$protocolo, "323260000099999")
  expect_true(resposta$recuperada)
  expect_identical(nfe_ler(resposta$xml_autorizado)$notas$situacao, 100L)
  expect_match(resposta$problema, "mudou depois (a consulta pela chave voltou 101)", fixed = TRUE)
  # Retorno 110 e protocolo 301: a mesma denegação, sem "mudou depois".
  httr2::local_mocked_responses(function(req) {
    if (e_a_consulta(req)) {
      return(resposta_da_sefaz("NFeConsultaProtocolo4", retorno_da_consulta(110, "Uso Denegado", protocolo_da_nota(
        301, "Uso Denegado: Irregularidade fiscal do emitente", digest = digest_da_assinatura(assinada)))))
    }
    stop("Timeout was reached")
  })
  denegada = sefaz_autorizar(assinada, CERTIFICADO_DA_AUTORIZACAO, "teste")
  expect_identical(denegada$situacao, 301L)
  expect_true(denegada$recuperada)
  expect_true(is.na(denegada$problema))
})
