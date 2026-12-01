# Os eventos do CT-e (CTeRecepcaoEventoV4): o cancelamento do CT-e pelo emitente (110111) e, do tomador, a prestação do
# serviço em desacordo (610110) e o cancelamento dela (610111). Pelo MOC do CT-e 4.00, o evento vai sozinho (sem lote e
# sem compactação) ao autorizador do CT-e, e o retorno é o retEventoCTe. Só o ambiente de homologação.

#' @include sefaz.R assinatura.R sefaz_evento.R
NULL

NAMESPACE_DO_CTE = "http://www.portalfiscal.inf.br/cte"

#' Cancelar um CT-e
#'
#' Registra no autorizador da UF da chave o cancelamento de um CT-e (também o
#' simplificado) ou de um CT-e OS autorizado (o evento 110111), com o
#' protocolo da autorização e a justificativa. O prazo e o que impede o
#' cancelamento (um evento registrado depois da autorização, por exemplo) são
#' conferidos pela SEFAZ, que responde com o motivo.
#'
#' O autor é o emitente da chave, e o certificado pode ser o de outro
#' estabelecimento da empresa (o mesmo CNPJ-base); no CT-e de emitente
#' pessoa física, o certificado é o do CPF dele. Por enquanto só o ambiente
#' de **homologação**.
#'
#' @param chave A chave de acesso do CT-e (modelo 57) ou do CT-e OS (67).
#' @param protocolo O protocolo de autorização do CT-e (15 algarismos), como o
#'   [sefaz_cte_autorizar()] devolve.
#' @param justificativa O motivo do cancelamento, de 15 a 255 caracteres.
#' @inheritParams sefaz_cancelar
#' @return Um `data.frame` com uma linha, como o de [sefaz_cancelar()]: a
#'   situação 135 é o cancelamento registrado, e `xml_evento` traz o
#'   `procEventoCTe`, que o [eventos_ler()] lê.
#' @seealso [sefaz_cte_autorizar()], [sefaz_situacao()]
#' @source Os schemas `eventoCTe_v4.00.xsd` e `evCancCTe_v4.00.xsd` (pacote
#'   PL_CTe_400, NT 2026.005); o Manual de Orientação do Contribuinte do CT-e
#'   4.00 (Recepção de Evento). Testado na SVRS de homologação em 16/11/2026.
#' @examples
#' \dontrun{
#' cte = sefaz_cte_autorizar("cte_assinado.xml", "empresa.pfx", Sys.getenv("SENHA_DO_CERTIFICADO"))
#' sefaz_cte_cancelar(cte$chave, cte$protocolo, "FRETE EMITIDO PARA O TOMADOR ERRADO", "empresa.pfx",
#'                    Sys.getenv("SENHA_DO_CERTIFICADO"))
#' }
#' @export
sefaz_cte_cancelar = function(chave, protocolo, justificativa, certificado, senha, ambiente = "homologacao") {
  conferir_ambiente(ambiente, "CT-e")
  if (length(protocolo) != 1 || is.na(protocolo) || !grepl("^[0-9]{15}$", protocolo)) {
    stop("Informe o protocolo de autoriza\u00e7\u00e3o do CT-e (15 algarismos).", call. = FALSE)
  }
  conferir_texto_do_evento(justificativa, "justificativa", 15, 255)
  detalhe = paste0("<evCancCTe><descEvento>Cancelamento</descEvento><nProt>", protocolo, "</nProt><xJust>",
                   escapar_texto_canonico(justificativa), "</xJust></evCancCTe>")
  registrar_evento_do_cte(chave, "110111", 1, detalhe, certificado, senha, ambiente, autor = "emitente")
}

#' Registrar a prestação do serviço em desacordo (CT-e)
#'
#' O tomador do serviço informa ao Fisco que o CT-e (ou o CT-e OS) que o cita
#' está em desacordo com o serviço prestado (o evento 610110). O prazo é de 45
#' dias da autorização do CT-e. `sefaz_cte_cancelar_desacordo()` cancela o
#' evento registrado por engano (o 610111).
#'
#' O autor do evento é o tomador do serviço (a regra N19 do MOC do CT-e
#' rejeita outro), e o certificado tem de ter o CNPJ-base (ou o CPF) dele. Sem
#' `tomador`, o autor é o CNPJ do certificado; quando o tomador é uma filial e
#' o certificado é o da matriz, informe o CNPJ da filial. Por enquanto só o
#' ambiente de **homologação**.
#'
#' @param chave A chave de acesso do CT-e (modelo 57) ou do CT-e OS (67).
#' @param observacao O motivo do desacordo, de 15 a 255 caracteres.
#' @param sequencia O número do evento para o CT-e: 1 no primeiro (até 20).
#' @param tomador Opcional: o CNPJ (ou o CPF) do tomador do serviço, quando
#'   não é o do certificado (o mesmo CNPJ-base).
#' @inheritParams sefaz_cancelar
#' @return Um `data.frame` com uma linha, como o de [sefaz_cancelar()]: a
#'   situação 135 é o evento registrado, e `xml_evento` traz o
#'   `procEventoCTe`, que o [eventos_ler()] lê.
#' @seealso [sefaz_situacao()] para ver os eventos do CT-e.
#' @source Manual de Orientação do Contribuinte do CT-e 4.00, on-line (Recepção
#'   de Evento: Parte Geral e Eventos Específicos, item 5); os schemas
#'   `eventoCTe_v4.00.xsd`, `evPrestDesacordo_v4.00.xsd` e
#'   `evCancPrestDesacordo_v4.00.xsd` (pacote PL_CTe_400).
#' @examples
#' \dontrun{
#' sefaz_cte_desacordo("35261012ABC34501DE35570010000005551876543210",
#'                     "FRETE COBRADO EM DUPLICIDADE NA MESMA VIAGEM", "empresa.pfx",
#'                     Sys.getenv("SENHA_DO_CERTIFICADO"))
#' }
#' @export
sefaz_cte_desacordo = function(chave, observacao, certificado, senha, sequencia = 1, ambiente = "homologacao",
                               tomador = NULL) {
  conferir_ambiente(ambiente, "CT-e")
  conferir_texto_do_evento(observacao, "observacao", 15, 255)
  detalhe = paste0("<evPrestDesacordo><descEvento>Prestacao do Servico em Desacordo</descEvento>",
                   "<indDesacordoOper>1</indDesacordoOper><xObs>", escapar_texto_canonico(observacao),
                   "</xObs></evPrestDesacordo>")
  registrar_evento_do_cte(chave, "610110", sequencia, detalhe, certificado, senha, ambiente, tomador)
}

#' @rdname sefaz_cte_desacordo
#' @param protocolo_do_desacordo O protocolo do evento de desacordo que vai ser
#'   cancelado (15 algarismos).
#' @export
sefaz_cte_cancelar_desacordo = function(chave, protocolo_do_desacordo, certificado, senha, sequencia = 1,
                                        ambiente = "homologacao", tomador = NULL) {
  conferir_ambiente(ambiente, "CT-e")
  if (length(protocolo_do_desacordo) != 1 || is.na(protocolo_do_desacordo) ||
      !grepl("^[0-9]{15}$", protocolo_do_desacordo)) {
    stop("Informe o protocolo do evento de desacordo (15 algarismos).", call. = FALSE)
  }
  detalhe = paste0("<evCancPrestDesacordo><descEvento>Cancelamento Prestacao do Servico em Desacordo</descEvento>",
                   "<nProtEvPrestDes>", protocolo_do_desacordo, "</nProtEvPrestDes></evCancPrestDesacordo>")
  registrar_evento_do_cte(chave, "610111", sequencia, detalhe, certificado, senha, ambiente, tomador)
}

# O schema do detalhe de cada evento do CT-e (em inst/schemas/cte), que a mensagem assinada segue antes de ir à SEFAZ.
SCHEMA_DO_DETALHE_DO_EVENTO_DO_CTE = c("110111" = "evCancCTe_v4.00.xsd", "610110" = "evPrestDesacordo_v4.00.xsd",
                                       "610111" = "evCancPrestDesacordo_v4.00.xsd")

# `autor` diz quem registra: o tomador (o informado ou o do certificado) ou o emitente da chave.
registrar_evento_do_cte = function(chave, codigo_do_evento, sequencia, detalhe, certificado, senha, ambiente,
                                   tomador = NULL, autor = "tomador") {
  exigir_pacotes(c("httr2", "curl", "openssl"))
  sequencia = suppressWarnings(as.integer(sequencia))
  if (length(sequencia) != 1 || is.na(sequencia) || sequencia < 1 || sequencia > 20) {
    stop("Informe a sequ\u00eancia do evento: de 1 a 20.", call. = FALSE)
  }
  montado = montar_o_evento_do_cte(chave, codigo_do_evento, sequencia, detalhe, certificado, senha, ambiente, tomador,
                                   autor)
  if (is.null(montado$pedido)) {
    return(montado$linha)
  }
  pasta_temporaria = tempfile("rnfe_")
  dir.create(pasta_temporaria)
  on.exit(unlink(pasta_temporaria, recursive = TRUE), add = TRUE)
  conexao = preparar_conexao(certificado, senha, pasta_temporaria)
  resposta = enviar_pedidos(list(montado$pedido), conexao)[[1]]
  linha = completar_evento_do_cte(montado$linha, ler_resposta(resposta, "retEventoCTe"), montado$evento_assinado, ambiente)
  attr(linha$registro, "tzone") = "America/Sao_Paulo"
  linha
}

# A linha do evento, o evento assinado e o pedido, sem mandar nada. O autor é o tomador (o informado ou o do
# certificado) ou o emitente da chave; o órgão, a UF da chave, cujo autorizador recebe o evento.
montar_o_evento_do_cte = function(chave, codigo_do_evento, sequencia, detalhe, certificado, senha, ambiente,
                                  tomador = NULL, autor = "tomador") {
  chave_limpa = limpar_chaves(chave)
  partes = chave_decompor(chave_limpa)
  if (length(chave_limpa) != 1 || !partes$valida || !(partes$modelo %in% c("57", "67"))) {
    stop("Informe a chave de um CT-e ou CT-e OS (44 posi\u00e7\u00f5es, com o d\u00edgito certo).", call. = FALSE)
  }
  conferir_certificado(certificado, senha)
  if (autor == "emitente") {
    autor_do_evento = autor_emitente_do_cte(partes, certificado, senha)
  } else {
    autor_do_evento = autor_informado_ou_do_certificado(tomador, certificado, senha, "tomador")
  }
  linha = data.frame(
    chave = chave_limpa, evento = codigo_do_evento, sequencia = sequencia, ambiente = ambiente,
    situacao_lote = NA_integer_, motivo_lote = NA_character_, situacao = NA_integer_, motivo = NA_character_,
    protocolo = NA_character_, registro = as.POSIXct(NA), xml_evento = NA_character_, endereco = NA_character_,
    problema = NA_character_
  )
  servico = servico_da_uf(partes$uf, "CteRecepcaoEventoV4", ambiente, "CT-e", partes$forma_emissao)
  if (is.null(servico)) {
    linha$problema = "a Rela\u00e7\u00e3o de Servi\u00e7os Web n\u00e3o traz o servi\u00e7o de eventos do CT-e para a UF"
    return(list(linha = linha, pedido = NULL))
  }
  linha$endereco = servico$endereco
  campo_do_autor = if (autor_do_evento$tipo_documento == "CPF") "CPF" else "CNPJ"
  identificador = paste0("ID", codigo_do_evento, chave_limpa, sprintf("%03d", sequencia))
  evento = paste0(
    '<eventoCTe xmlns="', NAMESPACE_DO_CTE, '" versao="4.00"><infEvento Id="', identificador, '"><cOrgao>',
    partes$codigo_uf, "</cOrgao><tpAmb>", AMBIENTES_LIBERADOS[[ambiente]], "</tpAmb><", campo_do_autor, ">",
    autor_do_evento$documento, "</", campo_do_autor, "><chCTe>", chave_limpa, "</chCTe><dhEvento>", data_hora_do_evento(Sys.time()),
    "</dhEvento><tpEvento>", codigo_do_evento, "</tpEvento><nSeqEvento>", sequencia,
    '</nSeqEvento><detEvento versaoEvento="4.00">', detalhe, "</detEvento></infEvento></eventoCTe>"
  )
  evento_assinado = sub("^<\\?xml[^>]*\\?>\\s*", "", xml_assinar(evento, certificado, senha))
  conferir_o_evento_no_schema(evento_assinado, "cte", "eventoCTe_v4.00.xsd", SCHEMA_DO_DETALHE_DO_EVENTO_DO_CTE[[codigo_do_evento]])
  list(linha = linha, evento_assinado = evento_assinado,
       pedido = montar_pedido(servico$endereco, "CTeRecepcaoEventoV4", "cteRecepcaoEvento", evento_assinado,
                              familia = "cte"))
}

# O autor do evento do emitente do CT-e: o documento da chave (o CNPJ, ou o CPF do emitente pessoa física, que o
# chave_decompor() reconhece pelos dígitos), com o certificado do mesmo CNPJ-base ou do mesmo CPF.
autor_emitente_do_cte = function(partes, certificado, senha) {
  if (identical(partes$tipo_documento, "CPF")) {
    autor = list(tipo_documento = "CPF", documento = substr(partes$documento_emitente, 4, 14))
  } else {
    autor = list(tipo_documento = "CNPJ", documento = partes$documento_emitente)
  }
  conferir_o_certificado_do_autor(autor, certificado, senha, "o emitente da chave")
  autor
}

# O retorno do evento (sem lote: a situação vem só no infEvento); o evento registrado ganha o procEventoCTe.
completar_evento_do_cte = function(linha, resposta_lida, evento_assinado, ambiente) {
  if (!is.na(resposta_lida$problema)) {
    linha$problema = resposta_lida$problema
    return(linha)
  }
  retorno = resposta_lida$retorno
  informacao = xml2::xml_find_first(retorno, "./*[local-name()='infEvento']")
  if (!identical(texto_do_retorno(informacao, "tpAmb"), as.character(AMBIENTES_LIBERADOS[[ambiente]]))) {
    linha$problema = "a SEFAZ respondeu de outro ambiente"
    return(linha)
  }
  chave_do_retorno = texto_do_retorno(informacao, "chCTe")
  if (!is.na(chave_do_retorno) && !identical(chave_do_retorno, linha$chave)) {
    linha$problema = "a SEFAZ respondeu sobre outra chave"
    return(linha)
  }
  if (retorno_de_outro_evento(informacao, linha)) {
    linha$problema = PROBLEMA_DO_RETORNO_DE_OUTRO_EVENTO
    return(linha)
  }
  linha$situacao = as.integer(texto_do_retorno(informacao, "cStat"))
  linha$motivo = texto_do_retorno(informacao, "xMotivo")
  linha$protocolo = texto_do_retorno(informacao, "nProt")
  linha$registro = data_hora_da_consulta(texto_do_retorno(informacao, "dhRegEvento"))
  if (linha$situacao %in% SITUACOES_DO_EVENTO_REGISTRADO) {
    texto_do_retorno_do_evento = trimws(as.character(xml2::xml_new_root(retorno), options = "no_declaration"))
    linha$xml_evento = paste0('<?xml version="1.0" encoding="UTF-8"?><procEventoCTe xmlns="', NAMESPACE_DO_CTE,
                              '" versao="4.00">', evento_assinado, texto_do_retorno_do_evento, "</procEventoCTe>")
  }
  linha
}
