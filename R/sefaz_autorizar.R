# A autorização da NF-e e da NFC-e (NFeAutorizacao4): o lote com uma nota só, no modo síncrono (a NT 2023.002 v1.02
# acaba com o assíncrono em 05/04/2027), e, quando a SEFAZ responde "lote recebido" (103) mesmo assim, a consulta do
# recibo (NFeRetAutorizacao4). Em produção, só a NF-e (DOCUMENTOS_EM_PRODUCAO, em sefaz.R).

#' @include sefaz.R assinatura.R
NULL

# Quantas vezes o recibo é consultado, e o intervalo entre uma e outra, quando a SEFAZ processa o lote depois.
TENTATIVAS_DO_RECIBO = 5
ESPERA_ENTRE_AS_TENTATIVAS = 3
# As situações do protocolo que autorizam o uso: 100 (autorizado), 150 (fora de prazo) e 120 (com alerta, NT 2026.002).
SITUACOES_AUTORIZADAS = c(100L, 120L, 150L)
# As da denegação (110, 301, 302 e 303): a nota fica guardada na SEFAZ com o protocolo da denegação (o item 5.1.6 do
# MOC 7.0), e o emitente guarda o nfeProc dela também.
SITUACOES_DENEGADAS = c(110L, 301L, 302L, 303L)
# A situação do recibo cujo lote ainda está em processamento: só ela é consultada de novo.
RECIBO_EM_PROCESSAMENTO = 105L
# As rejeições do envio que dizem que a SEFAZ já tem uma nota com o mesmo modelo, UF, emitente, série e número (a chave
# natural, item 2.2.7 do MOC 7.0): 204 (duplicidade, regra 2B08-20 do Anexo I), 218 (cancelada, 2B08-30) e 205
# (denegada, 2B08-40). A nota que está lá pode ser esta mesma (o envio anterior ficou sem resposta), e o protocolo
# dela vem da consulta pela chave.
SITUACOES_DA_NOTA_QUE_JA_ESTA_LA = c(204L, 205L, 218L)
# A 539 (regra 2B08-10, facultativa): a nota que está lá tem outra chave de acesso, que vem no motivo.
DUPLICIDADE_COM_OUTRA_CHAVE = 539L
# A 635 (regra 2B08-50, facultativa): uma nota com este número e série já chegou e espera o processamento.
NUMERO_AGUARDANDO_PROCESSAMENTO = 635L
# O recibo que a SEFAZ não acha (106): não se sabe o que aconteceu com a nota.
RECIBO_NAO_LOCALIZADO = 106L
# Na consulta pela chave (item 5.4.4 do MOC 7.0): 217, a SEFAZ não tem a nota (regra J03); 561, 562 e 613, ela tem
# uma nota com este número e outra chave (J05, J04 e J06).
CHAVE_QUE_A_SEFAZ_NAO_TEM = 217L
NUMERO_COM_OUTRA_CHAVE = c(561L, 562L, 613L)

#' Enviar a NF-e para autorização
#'
#' Manda cada NF-e ou NFC-e assinada para a SEFAZ autorizar e devolve, de cada
#' uma, a resposta: a situação (100 é autorizada), o motivo, o protocolo e o
#' XML autorizado (o `nfeProc`, a nota com o protocolo), pronto para guardar.
#' Cada nota vai num lote só dela, no modo síncrono, como a SEFAZ passa a
#' exigir; quando ela responde que recebeu o lote para processar depois (103),
#' o RNFe consulta o recibo até a resposta chegar.
#'
#' Quando o envio fica sem resposta (a conexão caiu, o tempo acabou, o recibo
#' não trouxe o resultado ou não foi achado), ou a SEFAZ responde que já tem
#' uma nota com o mesmo número (204, duplicidade; 205, denegada; 218,
#' cancelada), o RNFe consulta a nota pela chave. Se a SEFAZ tem esta chave e o
#' `digVal` do protocolo é o resumo do `infNFe` desta nota (calculado de novo,
#' e igual ao da assinatura), a nota autorizada é esta: o protocolo e o
#' `nfeProc` vêm da consulta, e a linha fica com `recuperada` `TRUE`. Se o
#' conteúdo é outro, se a SEFAZ não tem a chave (217), tem o número com outra
#' chave (539 no envio; 561, 562 e 613 na consulta) ou ainda processa outra
#' nota com o mesmo número (635), o `problema` diz o que fazer, e a outra
#' chave, quando a SEFAZ a manda. Sem resposta e sem a chave na SEFAZ, a nota
#' pode ir de novo, sempre o mesmo XML: ela pode ser autorizada logo depois.
#'
#' A nota em contingência pela SVC (`tpEmis` 6, a SVC-AN, ou 7, a SVC-RS; veja
#' o `contingencia` do [nfe_montar()]) vai à SVC da UF dela; a de outra SVC e
#' a NFC-e com o `tpEmis` da SVC são recusadas antes do envio. A consulta
#' ([sefaz_situacao()]) e os eventos ([sefaz_cancelar()] e os outros) da nota
#' da SVC também vão à SVC: logo depois da autorização, a SEFAZ da UF ainda não
#' a conhece (rejeição 494, "chave de acesso inexistente", na homologação).
#'
#' Em produção (`ambiente = "producao"`) vai só a NF-e (modelo 55), e a nota
#' tem de vir com `tpAmb` 1; na homologação, com `tpAmb` 2. A nota de um
#' ambiente mandada ao outro é recusada antes de qualquer conexão, e a NFC-e em
#' produção também, por enquanto.
#' A conexão é a mesma do [sefaz_status()].
#'
#' @param xml As notas assinadas (veja [xml_assinar()]): o caminho de cada
#'   arquivo ou o próprio texto do XML, um por nota.
#' @inheritParams sefaz_status
#' @return Um `data.frame` com uma linha por nota: `chave`, `modelo`, `uf`,
#'   `autorizador`, `ambiente`, `situacao_lote` e `motivo_lote` (o que a SEFAZ
#'   disse do lote: 104 é processado), `recibo` (quando ela processou depois),
#'   `situacao` e `motivo` (o protocolo da nota: 100 autorizada, 150 autorizada
#'   fora de prazo, 120 autorizada com alerta, as outras são rejeição ou
#'   denegação), `protocolo`, `autorizacao` (data e hora), `xml_autorizado` (o
#'   `nfeProc`, na nota autorizada e na denegada, que a SEFAZ guarda com o
#'   protocolo da denegação), `recuperada` (`TRUE` quando o protocolo veio da
#'   consulta pela chave, porque o envio ficou sem resposta ou voltou 204, 205
#'   ou 218; na nota recuperada que foi cancelada depois, a `situacao` e o
#'   `motivo` são os de hoje, 101 por exemplo, e o `nfeProc` é o da
#'   autorização), `endereco` e `problema` (por que não deu para enviar ou
#'   entender a resposta).
#' @seealso [xml_assinar()], [sefaz_situacao()] para
#'   consultar depois.
#' @source Manual de Orientação do Contribuinte da NF-e (o serviço de
#'   autorização, o lote e o protocolo); os schemas `enviNFe_v4.00.xsd`,
#'   `retEnviNFe_v4.00.xsd`, `consReciNFe_v4.00.xsd` e `procNFe_v4.00.xsd`; o
#'   WSDL do NFeAutorizacao4 (operação `nfeAutorizacaoLote`) e do
#'   NFeRetAutorizacao4 (`nfeRetAutorizacaoLote`); a NT 2023.002 v1.02 (o fim da
#'   autorização assíncrona); a SVC de cada UF pela Relação de Serviços Web do
#'   Portal da NF-e. A duplicidade: o MOC 7.0 (a chave natural, item 2.2.7; o
#'   `digVal` do protocolo, campo PR10, "utilizado para conferir a integridade
#'   da NFe original"; as regras J03 a J06 da consulta pela chave, item
#'   5.4.4) e o Anexo I do MOC 7.0 (as regras 2B08-10, 539, facultativa;
#'   2B08-20, 204; 2B08-30, 218; 2B08-40, 205; 2B08-50, 635, facultativa).
#' @examples
#' \dontrun{
#' assinada = xml_assinar("nota.xml", "empresa.pfx", Sys.getenv("SENHA_DO_CERTIFICADO"))
#' resposta = sefaz_autorizar(assinada, "empresa.pfx", Sys.getenv("SENHA_DO_CERTIFICADO"))
#' resposta[, c("chave", "situacao", "motivo", "protocolo")]
#' writeLines(resposta$xml_autorizado, "nota_autorizada.xml", useBytes = TRUE)
#' }
#' @export
sefaz_autorizar = function(xml, certificado, senha, ambiente = "homologacao") {
  conferir_ambiente(ambiente)
  exigir_pacotes(c("httr2", "curl", "openssl"))
  notas = notas_para_autorizar(xml, ambiente)
  conferir_certificado(certificado, senha)
  pasta_temporaria = tempfile("rnfe_")
  dir.create(pasta_temporaria)
  on.exit(unlink(pasta_temporaria, recursive = TRUE), add = TRUE)
  conexao = preparar_conexao(certificado, senha, pasta_temporaria)

  linhas = notas$linhas
  enviaveis = which(is.na(linhas$problema))
  pedidos = list()
  for (posicao in enviaveis) {
    pedidos[[length(pedidos) + 1]] = pedido_da_autorizacao(linhas[posicao, ], notas$textos[posicao], ambiente)
  }
  respostas = enviar_pedidos(pedidos, conexao)
  # sem_desfecho: a nota foi, e não se sabe o que a SEFAZ fez com ela (sem resposta, ou o recibo sem resultado).
  linhas$sem_desfecho = FALSE
  for (numero in seq_along(enviaveis)) {
    posicao = enviaveis[numero]
    resposta_lida = ler_resposta(respostas[[numero]], "retEnviNFe")
    linhas[posicao, ] = completar_autorizacao(linhas[posicao, ], resposta_lida, notas$textos[posicao], ambiente)
    linhas$sem_desfecho[posicao] = !is.na(resposta_lida$problema)
  }
  linhas = consultar_os_recibos(linhas, notas$textos, conexao, ambiente)
  linhas = recuperar_pela_chave(linhas, notas$textos, conexao, ambiente)
  linhas$sem_desfecho = NULL
  attr(linhas$autorizacao, "tzone") = "America/Sao_Paulo"
  rownames(linhas) = NULL
  linhas
}

# Uma linha por nota, com o que dá para saber antes de enviar (a chave, o modelo, a UF e o endereço do serviço) ou o
# motivo de não enviar, e o texto da NFe de cada uma (sem a declaração do XML, que não vai dentro do lote).
notas_para_autorizar = function(xml, ambiente) {
  xml = as.character(xml)
  linhas = data.frame(
    chave = rep(NA_character_, length(xml)), modelo = NA_character_, uf = NA_character_, autorizador = NA_character_,
    ambiente = ambiente, situacao_lote = NA_integer_, motivo_lote = NA_character_, recibo = NA_character_,
    situacao = NA_integer_, motivo = NA_character_, protocolo = NA_character_, autorizacao = as.POSIXct(NA),
    xml_autorizado = NA_character_, recuperada = FALSE, endereco = NA_character_, problema = NA_character_
  )
  textos = rep(NA_character_, length(xml))
  for (posicao in seq_along(xml)) {
    lida = ler_a_nota_para_autorizar(xml[posicao], ambiente)
    if (!is.na(lida$problema)) {
      linhas$problema[posicao] = lida$problema
      next
    }
    linhas$chave[posicao] = lida$chave
    linhas$modelo[posicao] = lida$modelo
    linhas$uf[posicao] = UF_PELO_CODIGO[[substr(lida$chave, 1, 2)]]
    documento = if (lida$modelo == "65") "NFC-e" else "NF-e"
    problema = problema_da_svc(linhas$uf[posicao], lida$forma_de_emissao, documento, ambiente)
    if (!is.na(problema)) {
      linhas$problema[posicao] = problema
      next
    }
    servico = servico_da_uf(linhas$uf[posicao], "NFeAutorizacao", ambiente, documento, lida$forma_de_emissao)
    if (is.null(servico)) {
      linhas$problema[posicao] = "a Rela\u00e7\u00e3o de Servi\u00e7os Web n\u00e3o traz a autoriza\u00e7\u00e3o para a UF"
      next
    }
    linhas$autorizador[posicao] = servico$autorizador
    linhas$endereco[posicao] = servico$endereco
    textos[posicao] = lida$texto
  }
  list(linhas = linhas, textos = textos)
}

# A NFe de um XML, conferida: uma nota só, assinada, com o tpAmb do ambiente e um modelo que a autorização conhece.
ler_a_nota_para_autorizar = function(xml, ambiente) {
  resultado = list(problema = NA_character_)
  e_texto = !is.na(xml) && startsWith(trimws(xml), "<")
  if (is.na(xml) || (!e_texto && !file.exists(xml))) {
    resultado$problema = "arquivo n\u00e3o encontrado"
    return(resultado)
  }
  documento = tryCatch(xml2::read_xml(xml, options = "NOBLANKS"), error = function(erro) NULL)
  if (is.null(documento)) {
    resultado$problema = "n\u00e3o \u00e9 um XML v\u00e1lido"
    return(resultado)
  }
  notas = xml2::xml_find_all(documento, "//*[local-name()='NFe' and *[local-name()='infNFe']]")
  if (length(notas) != 1) {
    resultado$problema = paste0("o XML tem ", length(notas), " NF-e; mande uma por XML")
    return(resultado)
  }
  nota = notas[[1]]
  if (length(xml2::xml_find_all(nota, "*[local-name()='Signature']")) == 0) {
    resultado$problema = "a NF-e n\u00e3o est\u00e1 assinada (veja xml_assinar())"
    return(resultado)
  }
  ambiente_da_nota = xml2::xml_text(xml2::xml_find_first(nota, ".//*[local-name()='ide']/*[local-name()='tpAmb']"))
  if (!identical(ambiente_da_nota, as.character(AMBIENTES_LIBERADOS[[ambiente]]))) {
    resultado$problema = paste0("a NF-e tem o tpAmb ", ambiente_da_nota, ", e o envio vai ao ambiente de ", ambiente,
                                " (tpAmb ", AMBIENTES_LIBERADOS[[ambiente]], ")")
    return(resultado)
  }
  identificador = xml2::xml_attr(xml2::xml_find_first(nota, "*[local-name()='infNFe']"), "Id")
  chave = sub("^NFe", "", identificador)
  partes = chave_decompor(chave)
  if (!partes$valida || !(partes$modelo %in% c("55", "65"))) {
    resultado$problema = "o Id do infNFe n\u00e3o traz uma chave de NF-e ou NFC-e v\u00e1lida"
    return(resultado)
  }
  fora_da_producao = documento_fora_da_producao(if (partes$modelo == "65") "NFC-e" else "NF-e", ambiente)
  if (!is.na(fora_da_producao)) {
    resultado$problema = fora_da_producao
    return(resultado)
  }
  # A NFC-e não tem SVC (a contingência dela é a off-line, tpEmis 9); a NF-e da SVC vai à SVC da UF.
  if (partes$modelo == "65" && partes$forma_emissao %in% c(6L, 7L)) {
    resultado$problema = "a NFC-e n\u00e3o tem SVC: a conting\u00eancia dela \u00e9 a off-line (tpEmis 9)"
    return(resultado)
  }
  # O texto da NFe sozinha, com o namespace dela: é o que vai dentro do enviNFe.
  documento_da_nota = xml2::xml_new_root(nota)
  texto = as.character(documento_da_nota, options = "no_declaration")
  list(problema = NA_character_, chave = chave, modelo = partes$modelo, forma_de_emissao = partes$forma_emissao,
       texto = trimws(texto))
}

# O lote com uma nota, no modo síncrono (indSinc 1). O número do lote só precisa ser único para quem envia: vai o
# instante em milissegundos com dois dígitos sorteados (15 posições, o máximo do schema).
pedido_da_autorizacao = function(linha, texto_da_nota, ambiente) {
  numero_do_lote = paste0(format(floor(as.numeric(Sys.time()) * 1000), scientific = FALSE),
                          sprintf("%02d", sample.int(100, 1) - 1))
  numero_do_lote = substr(numero_do_lote, nchar(numero_do_lote) - 14, nchar(numero_do_lote))
  mensagem = paste0('<enviNFe xmlns="', NAMESPACE_DA_NFE, '" versao="4.00"><idLote>', numero_do_lote,
                    "</idLote><indSinc>1</indSinc>", texto_da_nota, "</enviNFe>")
  montar_pedido(linha$endereco, "NFeAutorizacao4", "nfeAutorizacaoLote", mensagem)
}

# O retorno do lote: a situação dele, o recibo (quando ele foi para processar depois) e, quando veio, o protocolo da
# nota. A nota autorizada ganha o nfeProc.
completar_autorizacao = function(linha, resposta_lida, texto_da_nota, ambiente) {
  if (!is.na(resposta_lida$problema)) {
    linha$problema = resposta_lida$problema
    return(linha)
  }
  retorno = resposta_lida$retorno
  if (!identical(texto_do_retorno(retorno, "tpAmb"), as.character(AMBIENTES_LIBERADOS[[ambiente]]))) {
    linha$problema = "a SEFAZ respondeu de outro ambiente"
    return(linha)
  }
  linha$situacao_lote = as.integer(texto_do_retorno(retorno, "cStat"))
  linha$motivo_lote = texto_do_retorno(retorno, "xMotivo")
  recibo = xml2::xml_find_first(retorno, "./*[local-name()='infRec']/*[local-name()='nRec']")
  if (!inherits(recibo, "xml_missing")) {
    linha$recibo = xml2::xml_text(recibo)
  }
  protocolo = xml2::xml_find_first(retorno, "./*[local-name()='protNFe']")
  # Sem protocolo e sem recibo, a SEFAZ recusou o lote inteiro (o 656, o 225): a nota nem foi analisada.
  if (inherits(protocolo, "xml_missing") && is.na(linha$recibo)) {
    linha$problema = paste0("a SEFAZ recusou o lote (", linha$situacao_lote, ", ", linha$motivo_lote, ")")
    return(linha)
  }
  completar_com_o_protocolo(linha, protocolo, texto_da_nota)
}

# O protocolo da nota (protNFe): a situação, o motivo, o número e a hora; na nota autorizada ou denegada, o nfeProc com
# a nota e o protocolo como a SEFAZ mandou.
completar_com_o_protocolo = function(linha, protocolo, texto_da_nota) {
  if (inherits(protocolo, "xml_missing")) {
    return(linha)
  }
  informacao = xml2::xml_find_first(protocolo, "./*[local-name()='infProt']")
  chave_do_protocolo = texto_do_retorno(informacao, "chNFe")
  if (!identical(chave_do_protocolo, linha$chave)) {
    linha$problema = "a SEFAZ respondeu sobre outra chave"
    return(linha)
  }
  linha$situacao = as.integer(texto_do_retorno(informacao, "cStat"))
  linha$motivo = texto_do_retorno(informacao, "xMotivo")
  linha$protocolo = texto_do_retorno(informacao, "nProt")
  linha$autorizacao = data_hora_da_consulta(texto_do_retorno(informacao, "dhRecbto"))
  if (linha$situacao %in% c(SITUACOES_AUTORIZADAS, SITUACOES_DENEGADAS)) {
    linha$xml_autorizado = montar_o_processo_da_nota(texto_da_nota, protocolo)
  }
  linha
}

# O nfeProc: a nota como foi enviada e o protocolo como a SEFAZ mandou, no namespace da NF-e.
montar_o_processo_da_nota = function(texto_da_nota, protocolo) {
  documento_do_protocolo = xml2::xml_new_root(protocolo)
  texto_do_protocolo = trimws(as.character(documento_do_protocolo, options = "no_declaration"))
  versao = xml2::xml_attr(protocolo, "versao")
  if (is.na(versao)) {
    versao = "4.00"
  }
  paste0('<?xml version="1.0" encoding="UTF-8"?><nfeProc xmlns="', NAMESPACE_DA_NFE, '" versao="', versao, '">',
         texto_da_nota, texto_do_protocolo, "</nfeProc>")
}

esperar_antes_do_recibo = function() {
  Sys.sleep(ESPERA_ENTRE_AS_TENTATIVAS)
}

# A nota cujo lote a SEFAZ recebeu para processar depois (103, com o recibo) é consultada pelo recibo, algumas vezes,
# com um intervalo entre elas; enquanto a SEFAZ responde "em processamento" (105), espera e pergunta de novo.
consultar_os_recibos = function(linhas, textos, conexao, ambiente) {
  for (tentativa in seq_len(TENTATIVAS_DO_RECIBO)) {
    pendentes = which(!is.na(linhas$recibo) & is.na(linhas$situacao) & is.na(linhas$problema))
    if (length(pendentes) == 0) {
      break
    }
    esperar_antes_do_recibo()
    pedidos = list()
    consultados = integer()
    for (posicao in pendentes) {
      servico = servico_da_uf(linhas$uf[posicao], "NFeRetAutorizacao", ambiente,
                              if (linhas$modelo[posicao] == "65") "NFC-e" else "NF-e",
                              chave_decompor(linhas$chave[posicao])$forma_emissao)
      if (is.null(servico)) {
        linhas$problema[posicao] = paste("a Rela\u00e7\u00e3o de Servi\u00e7os Web n\u00e3o traz a consulta do recibo",
                                         "para a UF: consulte a nota pela chave (sefaz_situacao())")
        linhas$sem_desfecho[posicao] = TRUE
        next
      }
      consultados = c(consultados, posicao)
      mensagem = paste0('<consReciNFe xmlns="', NAMESPACE_DA_NFE, '" versao="4.00"><tpAmb>',
                        AMBIENTES_LIBERADOS[[ambiente]], "</tpAmb><nRec>", linhas$recibo[posicao], "</nRec></consReciNFe>")
      pedidos[[length(pedidos) + 1]] = montar_pedido(servico$endereco, "NFeRetAutorizacao4", "nfeRetAutorizacaoLote",
                                                     mensagem)
    }
    respostas = enviar_pedidos(pedidos, conexao)
    for (numero in seq_along(consultados)) {
      posicao = consultados[numero]
      resposta_lida = ler_resposta(respostas[[numero]], "retConsReciNFe")
      if (!is.na(resposta_lida$problema)) {
        linhas$problema[posicao] = resposta_lida$problema
        linhas$sem_desfecho[posicao] = TRUE
        next
      }
      situacao_do_recibo = as.integer(texto_do_retorno(resposta_lida$retorno, "cStat"))
      linhas$situacao_lote[posicao] = situacao_do_recibo
      linhas$motivo_lote[posicao] = texto_do_retorno(resposta_lida$retorno, "xMotivo")
      protocolo = xml2::xml_find_first(resposta_lida$retorno, "./*[local-name()='protNFe']")
      linhas[posicao, ] = completar_com_o_protocolo(linhas[posicao, ], protocolo, textos[posicao])
      # Sem o protocolo, só o lote em processamento (105) é consultado de novo; o resto (106, lote não localizado, e as
      # rejeições do pedido, como o 656) é a resposta final do recibo. Depois do 106, a nota vai à consulta pela chave.
      if (inherits(protocolo, "xml_missing") && !identical(situacao_do_recibo, RECIBO_EM_PROCESSAMENTO)) {
        linhas$problema[posicao] = paste0("a consulta do recibo voltou ", situacao_do_recibo, " sem o protocolo da nota (",
                                          linhas$motivo_lote[posicao], ")")
        linhas$sem_desfecho[posicao] = identical(situacao_do_recibo, RECIBO_NAO_LOCALIZADO)
      }
    }
  }
  ainda_pendentes = !is.na(linhas$recibo) & is.na(linhas$situacao) & is.na(linhas$problema)
  linhas$problema[ainda_pendentes] = paste("a SEFAZ ainda n\u00e3o processou o lote: consulte o recibo ou a chave depois",
                                           "(sefaz_situacao())")
  linhas$sem_desfecho[ainda_pendentes] = TRUE
  linhas
}

# A nota cujo envio não disse o que aconteceu (sem resposta, ou o recibo sem resultado) e a que voltou com a SEFAZ já
# tendo uma nota com o mesmo número (204, 205, 218) são consultadas pela chave (NFeConsultaProtocolo4). Quando a SEFAZ
# tem a nota com esta chave e o digVal do protocolo é o resumo do infNFe desta nota, calculado de novo (o campo PR10 do
# MOC 7.0 existe para "conferir a integridade da NFe original"), a nota autorizada é esta: o protocolo e o nfeProc vêm
# da consulta, e a linha fica com recuperada = TRUE. Com outro digVal, ou outra chave, o XML autorizado não é este.
recuperar_pela_chave = function(linhas, textos, conexao, ambiente) {
  situacao_do_envio = linhas$situacao
  sem_protocolo = is.na(situacao_do_envio)
  situacao_do_envio[sem_protocolo] = linhas$situacao_lote[sem_protocolo]
  # A 539 já diz a outra chave: a consulta desta não traria nada.
  for (posicao in which(situacao_do_envio %in% DUPLICIDADE_COM_OUTRA_CHAVE)) {
    motivo = if (is.na(linhas$situacao[posicao])) linhas$motivo_lote[posicao] else linhas$motivo[posicao]
    linhas$problema[posicao] = problema_da_outra_chave(motivo)
  }
  # A 635: a outra nota com este número ainda não foi processada, e a consulta agora não diria nada.
  for (posicao in which(situacao_do_envio %in% NUMERO_AGUARDANDO_PROCESSAMENTO)) {
    linhas$problema[posicao] = paste("a SEFAZ j\u00e1 recebeu uma nota com este n\u00famero e s\u00e9rie e ainda a",
                                     "processa (635): espere e consulte a chave (sefaz_situacao()); se for mandar de",
                                     "novo, mande este mesmo XML, nunca outro n\u00famero para a mesma opera\u00e7\u00e3o")
  }
  a_consultar = which(!is.na(textos) & (linhas$sem_desfecho | situacao_do_envio %in% SITUACOES_DA_NOTA_QUE_JA_ESTA_LA))
  pedidos = list()
  consultadas = integer()
  pedido_de_cada_consultada = integer()
  pedido_de_cada_chave = integer()
  configuracoes = list()
  comecos = list()
  for (posicao in a_consultar) {
    chave = linhas$chave[posicao]
    # A mesma chave em duas linhas vai à SEFAZ uma vez só.
    if (chave %in% names(pedido_de_cada_chave)) {
      consultadas = c(consultadas, posicao)
      pedido_de_cada_consultada = c(pedido_de_cada_consultada, pedido_de_cada_chave[[chave]])
      next
    }
    comeco = comeco_da_situacao(chave, ambiente)
    if (is.null(comeco$pedido)) {
      linhas$problema[posicao] = paste0(o_que_o_envio_disse(linhas[posicao, ], situacao_do_envio[posicao]),
                                        "; a consulta pela chave n\u00e3o foi feita (", comeco$linha$problema, ")")
      next
    }
    pedidos[[length(pedidos) + 1]] = comeco$pedido
    configuracoes[[length(configuracoes) + 1]] = comeco$configuracao
    comecos[[length(comecos) + 1]] = comeco$linha
    pedido_de_cada_chave[chave] = length(pedidos)
    consultadas = c(consultadas, posicao)
    pedido_de_cada_consultada = c(pedido_de_cada_consultada, length(pedidos))
  }
  respostas = enviar_pedidos(pedidos, conexao)
  for (numero in seq_along(consultadas)) {
    posicao = consultadas[numero]
    pedido = pedido_de_cada_consultada[numero]
    resposta_lida = ler_resposta(respostas[[pedido]], configuracoes[[pedido]]$retorno)
    consulta = completar_situacao(comecos[[pedido]], resposta_lida, ambiente, configuracoes[[pedido]])
    linhas[posicao, ] = completar_pela_consulta(linhas[posicao, ], situacao_do_envio[posicao], consulta,
                                                resposta_lida$retorno, textos[posicao])
  }
  linhas
}

# A linha da nota com o que a consulta pela chave respondeu.
completar_pela_consulta = function(linha, situacao_do_envio, consulta, retorno, texto_da_nota) {
  antes = o_que_o_envio_disse(linha, situacao_do_envio)
  if (!is.na(consulta$problema)) {
    linha$problema = paste0(antes, "; a consulta pela chave n\u00e3o deu resposta (", consulta$problema,
                            "): consulte a chave depois (sefaz_situacao())")
    return(linha)
  }
  protocolo = xml2::xml_find_first(retorno, "./*[local-name()='protNFe']")
  if (inherits(protocolo, "xml_missing")) {
    linha$problema = problema_sem_o_protocolo(linha, situacao_do_envio, consulta, antes)
    return(linha)
  }
  informacao = xml2::xml_find_first(protocolo, "./*[local-name()='infProt']")
  if (!identical(texto_do_retorno(informacao, "chNFe"), linha$chave)) {
    linha$problema = paste0(antes, "; a consulta pela chave trouxe o protocolo de outra chave")
    return(linha)
  }
  digest_da_sefaz = texto_do_retorno(informacao, "digVal")
  if (is.na(digest_da_sefaz)) {
    linha$problema = paste0(antes, "; a consulta pela chave trouxe o protocolo sem o digVal, e n\u00e3o d\u00e1 para",
                            " conferir que a nota autorizada \u00e9 esta: confira com sefaz_situacao()")
    return(linha)
  }
  resumos = resumos_da_nota(texto_da_nota)
  # O resumo vem do infNFe como ele está agora, não do que a assinatura diz: a nota mudada depois de assinada não
  # passa pela autorização (a assinatura não confere), mas passaria por aqui se só a assinatura fosse lida.
  if (!identical(resumos$calculado, resumos$da_assinatura)) {
    linha$problema = paste0(antes, "; este XML foi alterado depois de assinado (o resumo do infNFe n\u00e3o \u00e9 o da",
                            " assinatura), ent\u00e3o n\u00e3o \u00e9 o que a SEFAZ tem: o XML que vale \u00e9 o",
                            " assinado antes da altera\u00e7\u00e3o")
    return(linha)
  }
  if (!identical(trimws(digest_da_sefaz), resumos$calculado)) {
    linha$problema = paste0(antes, "; a SEFAZ tem esta chave com outro conte\u00fado (o digVal do protocolo n\u00e3o",
                            " \u00e9 o desta nota): o XML autorizado \u00e9 o que foi enviado antes, n\u00e3o este")
    return(linha)
  }
  linha$problema = NA_character_
  linha = completar_com_o_protocolo(linha, protocolo, texto_da_nota)
  linha$recuperada = TRUE
  # A nota que mudou depois da autorização (cancelada: 101, 151, 155) guarda o nfeProc e o protocolo da autorização,
  # mas a situação e o motivo são os de hoje: quem filtra pela 100 não a toma por válida. Retorno e protocolo podem
  # trazer códigos diferentes da mesma autorização (100 e 150) ou denegação (110 e 301): isso não é mudança.
  if (!(consulta$situacao %in% c(SITUACOES_AUTORIZADAS, SITUACOES_DENEGADAS))) {
    linha$situacao = consulta$situacao
    linha$motivo = consulta$motivo
    linha$problema = paste0("a nota foi autorizada e mudou depois (a consulta pela chave voltou ", consulta$situacao,
                            "): veja os eventos com sefaz_situacao()")
  }
  linha
}

# O porquê de a nota não ter o protocolo, quando a consulta pela chave volta sem ele.
problema_sem_o_protocolo = function(linha, situacao_do_envio, consulta, antes) {
  if (identical(consulta$situacao, CHAVE_QUE_A_SEFAZ_NAO_TEM)) {
    # Logo depois do envio, a SEFAZ pode ainda estar processando a nota: só o mesmo XML pode ir de novo.
    if (linha$sem_desfecho) {
      return(paste0(antes, "; a SEFAZ ainda n\u00e3o tem esta chave (217): mande de novo este mesmo XML, nunca outro",
                    " n\u00famero para a mesma opera\u00e7\u00e3o (se a primeira for autorizada nesse meio tempo, o novo",
                    " envio volta 204 e o RNFe busca o protocolo)"))
    }
    # A consulta procura pela chave natural (regra J03): com outra chave, ela voltaria 561, 562 ou 613, não 217.
    return(paste0(antes, ", mas a consulta pela chave n\u00e3o a acha (217): as duas respostas da SEFAZ n\u00e3o",
                  " combinam; guarde este XML e consulte a chave de novo mais tarde (sefaz_situacao())"))
  }
  if (consulta$situacao %in% NUMERO_COM_OUTRA_CHAVE) {
    return(paste0(antes, "; ", problema_da_outra_chave(consulta$motivo)))
  }
  paste0(antes, "; a consulta pela chave voltou ", consulta$situacao, " (", consulta$motivo, ")")
}

o_que_o_envio_disse = function(linha, situacao_do_envio) {
  if (linha$sem_desfecho) {
    return(linha$problema)
  }
  motivo = if (is.na(linha$situacao)) linha$motivo_lote else linha$motivo
  paste0("a SEFAZ j\u00e1 tem uma nota com este n\u00famero (", situacao_do_envio, ", ", motivo, ")")
}

# A 539 e a consulta que volta 562 trazem, no motivo, a chave da nota que está na SEFAZ (opcional: nem toda SEFAZ manda).
problema_da_outra_chave = function(motivo) {
  qual = ""
  outra_chave = character()
  if (!is.na(motivo)) {
    outra_chave = regmatches(motivo, regexec("chNFe: *([0-9A-Z]{44})", motivo))[[1]]
  }
  if (length(outra_chave) == 2) {
    qual = paste0(" (", outra_chave[2], ")")
  }
  paste0("a SEFAZ j\u00e1 tem uma nota com este n\u00famero e outra chave", qual, ": a autorizada \u00e9 aquela, e este",
         " XML n\u00e3o vale; consulte-a com sefaz_situacao()")
}

# O resumo (SHA-1, em Base64) do infNFe como ele está, feito como na assinatura, e o DigestValue que a assinatura
# traz. A SEFAZ guarda o resumo como digVal.
resumos_da_nota = function(texto_da_nota) {
  documento = xml2::read_xml(texto_da_nota)
  informacao = xml2::xml_find_first(documento, "./*[local-name()='infNFe']")
  da_assinatura = xml2::xml_find_first(documento, paste0("./*[local-name()='Signature']/*[local-name()='SignedInfo']",
                                                         "/*[local-name()='Reference']/*[local-name()='DigestValue']"))
  resumos = list(calculado = NA_character_, da_assinatura = NA_character_)
  if (!inherits(informacao, "xml_missing")) {
    resumos$calculado = resumo_em_base64(xml_canonico(informacao), FALSE)
  }
  if (!inherits(da_assinatura, "xml_missing")) {
    resumos$da_assinatura = trimws(xml2::xml_text(da_assinatura))
  }
  resumos
}
