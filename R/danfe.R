# O DANFE da NF-e em PDF: A4 em retrato, folhas soltas, no leiaute de referência da NT 2026.010 v1.10 (o DANFE da
# Reforma Tributária, modelo vertical), que mantém a estrutura do Manual do DANFE (MOC 7.0, Anexo II: as medidas dos
# campos, a fonte Times, o código de barras CODE-128C da chave e as folhas adicionais) e acrescenta o CRT, os totais
# do IBS, da CBS e do IS e, em cada item, as bases, as alíquotas e os valores dos tributos.

#' @include pdf_comum.R
NULL

LARGURA_DO_A4 = 21
ALTURA_DO_A4 = 29.7
# As colunas do quadro dos produtos do modelo vertical da NT 2026.010, com a largura em centímetros (somam os 20,57 do
# quadro, nas proporções do modelo). O modelo não tem a coluna do código do produto, que o MOC pede: ele vai no começo
# da descrição.
COLUNAS_DOS_PRODUTOS_DO_DANFE = utils::read.table(header = TRUE, sep = ";", strip.white = TRUE, stringsAsFactors = FALSE, text = "
coluna          ; titulo                                     ; largura
descricao       ; DESCRI\u00c7\u00c3O DO PRODUTO / SERVI\u00c7O ; 4.44
cst_cfop        ; CST / CFOP                                 ; 1.20
quantidade      ; QTD / UN                                   ; 1.55
valor_unitario  ; VLR UNIT                                   ; 1.80
valor_total     ; VLR TOTAL                                  ; 1.78
bases           ; BASES DE C\u00c1LCULO                      ; 2.91
aliquotas       ; AL\u00cdQUOTAS                             ; 2.81
tributos        ; VALOR DOS TRIBUTOS                         ; 4.08
")
TAMANHO_DOS_PRODUTOS = 6
ALTURA_DA_LINHA_DOS_PRODUTOS = 0.27
FORMAS_DE_CONTINGENCIA_DO_DANFE = c("2" = "FS-IA", "4" = "EPEC", "5" = "FS-DA")
# A altura de uma linha de campos e o espaço do título de cada quadro, em centímetros (o Manual do DANFE, item 3.8.1).
ALTURA_DA_LINHA_DE_CAMPOS = 0.85
ESPACO_DO_TITULO_DO_QUADRO = 0.42
# O cabeçalho, que se repete em toda folha, termina na linha do CRT; nas folhas adicionais, os produtos vêm logo depois.
FIM_DO_CABECALHO = 9.01
TOPO_DOS_PRODUTOS_NAS_OUTRAS_FOLHAS = FIM_DO_CABECALHO + ESPACO_DO_TITULO_DO_QUADRO
# Na primeira folha, os produtos vão até os dados adicionais.
FIM_DOS_PRODUTOS_NA_PRIMEIRA_FOLHA = 25.91
TOPO_DOS_DADOS_ADICIONAIS = 26.33
ALTURA_DOS_DADOS_ADICIONAIS = 3.07
# O código do regime tributário (o CRT) por extenso, como o schema da NF-e o descreve.
TEXTOS_DO_CRT = c("1" = "1 - SIMPLES NACIONAL", "2" = "2 - SIMPLES NACIONAL - EXCESSO DE SUBLIMITE DE RECEITA BRUTA",
                  "3" = "3 - REGIME NORMAL", "4" = "4 - SIMPLES NACIONAL - MEI")

#' DANFE da NF-e em PDF
#'
#' Desenha o DANFE (o Documento Auxiliar da NF-e) de cada nota, em A4 retrato,
#' no leiaute de referência da NT 2026.010 v1.10 (o DANFE da Reforma
#' Tributária, modelo vertical), sobre a estrutura do Manual de Especificações
#' Técnicas do DANFE (MOC 7.0, Anexo II): o canhoto, o emitente, o quadro do
#' DANFE com a entrada ou saída, o número, a série e as folhas, o código de
#' barras CODE-128C e a chave de acesso, o protocolo de autorização, o código
#' do regime tributário (CRT), o destinatário, a fatura, os totais dos
#' produtos e da nota, os do ICMS e do IPI, os do IBS, da CBS e do Imposto
#' Seletivo, o ISSQN, o transportador e os volumes, os produtos e os dados
#' adicionais. Os itens e as informações complementares que não cabem seguem
#' em folhas adicionais, com o cabeçalho repetido. A nota de homologação leva
#' "SEM VALOR FISCAL" em marca d'água.
#'
#' Cada item traz a descrição (com o código do produto na frente, as
#' informações adicionais e o NCM e a classificação tributária do IBS e da CBS
#' embaixo), o CST e o CFOP, a quantidade e a unidade, os valores e, em três
#' colunas, as bases, as alíquotas e os valores do ICMS, do IBS (da UF e do
#' município), da CBS, do IPI e do IS. Quando o IBS ou a CBS têm redução de
#' alíquota (o grupo `gRed`), sai a alíquota efetiva; no item monofásico, os
#' campos da monofasia (na modalidade ad rem, a base em quantidade e a
#' alíquota por unidade, sem o "%"), cada tributo dela numa linha, com as
#' colunas das alíquotas e dos valores inteiras (o nome com o valor não cabe na
#' meia coluna); no IS por unidade de medida, também a
#' quantidade e a alíquota específica por unidade tributável. Os campos que a
#' NT faz condicionais (o FCP e o DIFAL, o ICMS e o IBS e a CBS monofásicos, a
#' fatura, o ISSQN e o QR Code) só aparecem quando o XML os traz; o tipo de
#' regime de apuração do IBS e da CBS fica em branco, reservado, até a NT que
#' dirá de onde ele vem.
#'
#' O DANFE só traz o que está no XML. A NT deixa, por enquanto, o preço
#' comercial com os tributos divergir do `vUnCom` e do `vProd`; como o leiaute
#' ainda não tem campo para ele, as colunas mostram os do XML. O "VALOR TOTAL
#' DA NOTA" é o `vNFTot` (o total com o IBS, a CBS e o IS) quando a nota o
#' traz, como o item 4.11 da NT manda, e o `vNF` quando não traz.
#'
#' Na nota emitida em contingência com formulário de segurança (FS ou FS-DA,
#' `tpEmis` 2 ou 5), vão o segundo código de barras "Dados da NF-e" e a
#' representação numérica dele (o item 3.9.2 do manual); na do EPEC (`tpEmis`
#' 4) ainda sem a autorização, o protocolo do EPEC (3.9.3). As duas levam
#' "EMITIDA EM CONTINGÊNCIA" no começo das informações complementares.
#'
#' Para a NFC-e, use [danfce_pdf()]. Precisa do pacote `qrcode` quando a nota
#' traz o QR Code (o `infNFeSupl`).
#'
#' @param xml A NF-e: o caminho do arquivo ou o texto do XML (o `nfeProc`, com
#'   o protocolo; sem ele, o campo do protocolo fica vazio).
#' @param arquivo O PDF a gravar.
#' @param protocolo_epec Na nota emitida em contingência EPEC e ainda não
#'   autorizada, o protocolo do evento EPEC e a data e a hora dele, como vão no
#'   campo (por exemplo, `"891260000001234 21/10/2026 10:00:00"`).
#' @return O caminho do PDF, invisível.
#' @seealso [danfce_pdf()], [dacce_pdf()], [nfe_ler()]
#' @source Nota Técnica 2026.010 v1.10 (DANFE Reforma Tributária, Portal da
#'   NF-e, 07/12/2026): os itens 4.1 a 4.13 e o modelo vertical; Manual de
#'   Orientação do Contribuinte 7.0, Anexo II: Manual de Especificações
#'   Técnicas do DANFE e Código de Barras (outubro de 2020), itens 2 (o
#'   CODE-128C), 3.1 a 3.10 e o Anexo III.02; a Nota Técnica Conjunta
#'   2025.001, item 6 (o código de barras da chave com o CNPJ alfanumérico, em
#'   CODE-128 C e A); o schema da NF-e (o CRT e os grupos do IBS, da CBS e do
#'   IS).
#' @examples
#' nota = system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe")
#' danfe_pdf(nota, file.path(tempdir(), "danfe.pdf"))
#' @export
danfe_pdf = function(xml, arquivo, protocolo_epec = NULL) {
  documento = ler_o_xml_para_assinar(xml)
  informacao = xml2::xml_find_first(documento, "//*[local-name()='NFe']/*[local-name()='infNFe']")
  if (inherits(informacao, "xml_missing")) {
    stop("O XML n\u00e3o traz uma NF-e (o elemento NFe com o infNFe).", call. = FALSE)
  }
  if (identical(texto_pelo_caminho(informacao, "ide/mod"), "65")) {
    stop("A NFC-e (modelo 65) tem o DANFE NFC-e: use danfce_pdf().", call. = FALSE)
  }
  nota = dados_do_danfe(documento, informacao)
  if (!is.na(nota$qrcode)) {
    exigir_pacotes("qrcode")
  }
  nota$protocolo_epec = if (is.null(protocolo_epec)) NA_character_ else as.character(protocolo_epec)
  abrir_o_pdf(arquivo, LARGURA_DO_A4, ALTURA_DO_A4)
  on.exit(grDevices::dev.off(), add = TRUE)
  # A primeira folha abre antes de dividir os itens: a medida dos textos precisa da folha aberta.
  grid::grid.newpage()
  nota$quadro_da_fatura = linhas_da_fatura(nota)
  paginas = paginar_o_danfe(nota)
  for (numero in seq_along(paginas)) {
    if (numero > 1) {
      grid::grid.newpage()
    }
    desenhar_pagina_do_danfe(nota, paginas[[numero]], numero, length(paginas))
  }
  invisible(arquivo)
}

# O que o DANFE mostra, lido do XML: os campos de cada quadro, os itens e as linhas das informações complementares.
dados_do_danfe = function(documento, informacao) {
  campo = list()
  caminhos = c(
    chave = "@Id", numero = "ide/nNF", serie = "ide/serie", tipo_operacao = "ide/tpNF", natureza = "ide/natOp",
    emissao = "ide/dhEmi|ide/dEmi", saida = "ide/dhSaiEnt|ide/dSaiEnt", hora_saida = "ide/hSaiEnt", tipo_emissao = "ide/tpEmis",
    ambiente = "ide/tpAmb", emitente_nome = "emit/xNome", emitente_fantasia = "emit/xFant",
    emitente_documento = "emit/CNPJ|emit/CPF", emitente_ie = "emit/IE", emitente_iest = "emit/IEST", emitente_im = "emit/IM",
    emitente_crt = "emit/CRT",
    emitente_logradouro = "emit/enderEmit/xLgr", emitente_numero = "emit/enderEmit/nro", emitente_complemento = "emit/enderEmit/xCpl",
    emitente_bairro = "emit/enderEmit/xBairro", emitente_municipio = "emit/enderEmit/xMun", emitente_uf = "emit/enderEmit/UF",
    emitente_cep = "emit/enderEmit/CEP", emitente_fone = "emit/enderEmit/fone",
    destinatario_nome = "dest/xNome", destinatario_documento = "dest/CNPJ|dest/CPF|dest/idEstrangeiro",
    destinatario_ie = "dest/IE", destinatario_logradouro = "dest/enderDest/xLgr", destinatario_numero = "dest/enderDest/nro",
    destinatario_complemento = "dest/enderDest/xCpl", destinatario_bairro = "dest/enderDest/xBairro",
    destinatario_municipio = "dest/enderDest/xMun", destinatario_uf = "dest/enderDest/UF", destinatario_cep = "dest/enderDest/CEP",
    destinatario_fone = "dest/enderDest/fone",
    base_icms = "total/ICMSTot/vBC", valor_icms = "total/ICMSTot/vICMS", base_st = "total/ICMSTot/vBCST",
    valor_st = "total/ICMSTot/vST", valor_produtos = "total/ICMSTot/vProd", valor_frete = "total/ICMSTot/vFrete",
    valor_seguro = "total/ICMSTot/vSeg", valor_desconto = "total/ICMSTot/vDesc", valor_outros = "total/ICMSTot/vOutro",
    valor_ipi = "total/ICMSTot/vIPI", valor_nota = "total/ICMSTot/vNF", valor_tributos = "total/ICMSTot/vTotTrib",
    valor_nota_com_tributos = "total/vNFTot",
    valor_fcp = "total/ICMSTot/vFCP", valor_fcp_st = "total/ICMSTot/vFCPST", valor_difal = "total/ICMSTot/vICMSUFDest",
    valor_fcp_uf_destino = "total/ICMSTot/vFCPUFDest", base_icms_monofasico = "total/ICMSTot/qBCMono",
    valor_icms_monofasico = "total/ICMSTot/vICMSMono", base_icms_monofasico_retencao = "total/ICMSTot/qBCMonoReten",
    valor_icms_monofasico_retencao = "total/ICMSTot/vICMSMonoReten",
    valor_cbs = "total/IBSCBSTot/gCBS/vCBS", valor_ibs_uf = "total/IBSCBSTot/gIBS/gIBSUF/vIBSUF",
    valor_ibs_municipio = "total/IBSCBSTot/gIBS/gIBSMun/vIBSMun", valor_is = "total/ISTot/vIS",
    valor_ibs_monofasico = "total/IBSCBSTot/gMono/vIBSMono", valor_cbs_monofasica = "total/IBSCBSTot/gMono/vCBSMono",
    valor_ibs_monofasico_retencao = "total/IBSCBSTot/gMono/vIBSMonoReten",
    valor_cbs_monofasica_retencao = "total/IBSCBSTot/gMono/vCBSMonoReten",
    servicos = "total/ISSQNtot/vServ", base_iss = "total/ISSQNtot/vBC", valor_iss = "total/ISSQNtot/vISS",
    modalidade_frete = "transp/modFrete", transportador_nome = "transp/transporta/xNome",
    transportador_documento = "transp/transporta/CNPJ|transp/transporta/CPF", transportador_ie = "transp/transporta/IE",
    transportador_endereco = "transp/transporta/xEnder", transportador_municipio = "transp/transporta/xMun",
    transportador_uf = "transp/transporta/UF", placa = "transp/veicTransp/placa", placa_uf = "transp/veicTransp/UF",
    antt = "transp/veicTransp/RNTC", fatura_valor_original = "cobr/fat/vOrig", fatura_desconto = "cobr/fat/vDesc",
    fatura_valor_liquido = "cobr/fat/vLiq", destinatario_uf_do_endereco = "dest/enderDest/UF",
    informacoes_fisco = "infAdic/infAdFisco", informacoes_complementares = "infAdic/infCpl"
  )
  for (nome in names(caminhos)) {
    if (caminhos[[nome]] == "@Id") {
      campo[[nome]] = sub("^NFe", "", xml2::xml_attr(informacao, "Id"))
    } else {
      campo[[nome]] = texto_pelo_caminho(informacao, caminhos[[nome]])
    }
  }
  # O grupo da monofasia nos totais (gMono) decide a linha do IBS e da CBS monofásicos, mesmo com os valores zerados.
  campo$tem_grupo_monofasico = !inherits(xml2::xml_find_first(
    informacao, "*[local-name()='total']/*[local-name()='IBSCBSTot']/*[local-name()='gMono']"), "xml_missing")
  campo$qrcode = texto_pelo_caminho(xml2::xml_find_first(documento, "//*[local-name()='NFe']"), "infNFeSupl/qrCode")
  protocolo = xml2::xml_find_first(documento, "//*[local-name()='protNFe']/*[local-name()='infProt']")
  campo$protocolo = texto_pelo_caminho(protocolo, "nProt")
  campo$autorizacao = texto_pelo_caminho(protocolo, "dhRecbto")
  campo$duplicatas = duplicatas_do_danfe(informacao)
  campo$fatura = texto_pelo_caminho(informacao, "cobr/fat/nFat")
  campo$itens = itens_do_danfe(informacao)
  campo$itens_do_quadro = itens_do_quadro_do_danfe(informacao)
  campo$volumes = soma_dos_volumes(informacao, "qVol", 0)
  campo$peso_liquido = soma_dos_volumes(informacao, "pesoL", 3)
  campo$peso_bruto = soma_dos_volumes(informacao, "pesoB", 3)
  campo$especie = textos_dos_volumes(informacao, "esp")
  campo$marca = textos_dos_volumes(informacao, "marca")
  campo$numeracao = textos_dos_volumes(informacao, "nVol")
  campo
}

# Os volumes transportados: a nota pode trazer mais de um grupo vol. As quantidades e os pesos somam (o quadro tem um
# campo de cada); a espécie, a marca e a numeração juntam os textos diferentes, separados por " / ".
valores_dos_volumes = function(informacao, campo) {
  caminho = paste0("*[local-name()='transp']/*[local-name()='vol']/*[local-name()='", campo, "']")
  xml2::xml_text(xml2::xml_find_all(informacao, caminho))
}

soma_dos_volumes = function(informacao, campo, casas) {
  valores = valores_dos_volumes(informacao, campo)
  if (length(valores) == 0) {
    return(NA_character_)
  }
  formatC(sum(as.numeric(valores)), format = "f", digits = casas)
}

textos_dos_volumes = function(informacao, campo) {
  valores = unique(valores_dos_volumes(informacao, campo))
  if (length(valores) == 0) {
    return(NA_character_)
  }
  paste(valores, collapse = " / ")
}

# As duplicatas, em texto curto (número, vencimento e valor), para o quadro da fatura.
duplicatas_do_danfe = function(informacao) {
  duplicatas = xml2::xml_find_all(informacao, "*[local-name()='cobr']/*[local-name()='dup']")
  textos = character()
  for (duplicata in duplicatas) {
    textos = c(textos, paste(texto_pelo_caminho(duplicata, "nDup"), data_do_xml(texto_pelo_caminho(duplicata, "dVenc")),
                             numero_brasileiro(as.numeric(texto_pelo_caminho(duplicata, "vDup")))))
  }
  textos
}

# Um item por linha, com o código, a descrição, a quantidade, a unidade e os valores: o que o DANFE NFC-e e o DANFE
# Simplificado mostram de cada item.
itens_do_danfe = function(informacao) {
  detalhes = xml2::xml_find_all(informacao, "*[local-name()='det']")
  linhas = list()
  for (detalhe in detalhes) {
    linhas[[length(linhas) + 1]] = data.frame(
      codigo = texto_pelo_caminho(detalhe, "prod/cProd"), descricao = texto_pelo_caminho(detalhe, "prod/xProd"),
      unidade = texto_pelo_caminho(detalhe, "prod/uCom"),
      quantidade = numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "prod/qCom")), 2, 4),
      valor_unitario = numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "prod/vUnCom")), 2, 10),
      valor_total = numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "prod/vProd")))
    )
  }
  if (length(linhas) == 0) {
    return(data.frame())
  }
  do.call(rbind, linhas)
}

# Os itens da nota para o quadro dos produtos do DANFE, um por det, cada um numa lista com o conteúdo de cada coluna.
itens_do_quadro_do_danfe = function(informacao) {
  detalhes = xml2::xml_find_all(informacao, "*[local-name()='det']")
  itens = list()
  for (detalhe in detalhes) {
    itens[[length(itens) + 1]] = item_do_danfe(detalhe)
  }
  itens
}

# Um item: a descrição com o código na frente, as informações adicionais do produto (com o FCP e a unidade tributável,
# que o manual manda imprimir ali), o NCM e a classificação tributária do IBS e da CBS (o modelo da NT 2026.010), e as
# linhas de cada coluna.
item_do_danfe = function(detalhe) {
  codigo_do_produto = texto_pelo_caminho(detalhe, "prod/cProd")
  descricao = texto_pelo_caminho(detalhe, "prod/xProd")
  if (!is.na(codigo_do_produto)) {
    descricao = paste(codigo_do_produto, "-", descricao)
  }
  unidade_comercial = texto_pelo_caminho(detalhe, "prod/uCom")
  if (is.na(unidade_comercial)) {
    unidade_comercial = ""
  }
  tributos = tributos_do_item(detalhe)
  list(
    descricao = descricao,
    adicionais = informacoes_adicionais_do_item(detalhe),
    identificacao = identificacao_do_item(detalhe),
    cst_cfop = data.frame(rotulo = c("CST", "CFOP"),
                          valor = c(codigo_do_icms_do_item(detalhe), texto_pelo_caminho(detalhe, "prod/CFOP"))),
    quantidade = c(numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "prod/qCom")), 2, 4), unidade_comercial),
    valor_unitario = numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "prod/vUnCom")), 2, 10),
    valor_total = numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "prod/vProd"))),
    bases = bases_do_item(detalhe),
    tributos = tributos,
    posicoes_dos_tributos = posicoes_dos_tributos(tributos)
  )
}

# Em que linha do item e em que metade das colunas das alíquotas e dos valores fica cada tributo: os do modelo da NT
# 2026.010, dois a dois (a metade 0 à esquerda, a 1 à direita); os da monofasia, um por linha, nas colunas inteiras
# (metade NA), porque o rótulo deles com o valor não cabe na meia coluna nem um ponto menor.
posicoes_dos_tributos = function(tributos) {
  dois_a_dois = which(!tributos$linha_inteira)
  um_por_linha = which(tributos$linha_inteira)
  linhas_dos_pares = ceiling(length(dois_a_dois) / 2)
  data.frame(tributo = c(dois_a_dois, um_por_linha),
             linha = c(ceiling(seq_along(dois_a_dois) / 2), linhas_dos_pares + seq_along(um_por_linha)),
             metade = c((seq_along(dois_a_dois) - 1) %% 2, rep(NA, length(um_por_linha))))
}

# O código do ICMS do item: a origem e o CST (ou o CSOSN, no Simples Nacional).
codigo_do_icms_do_item = function(detalhe) {
  origem = texto_pelo_caminho(detalhe, "imposto/ICMS/*/orig")
  if (is.na(origem)) {
    origem = ""
  }
  situacao_tributaria = texto_pelo_caminho(detalhe, "imposto/ICMS/*/CST")
  if (is.na(situacao_tributaria)) {
    situacao_tributaria = texto_pelo_caminho(detalhe, "imposto/ICMS/*/CSOSN")
  }
  if (is.na(situacao_tributaria)) {
    situacao_tributaria = ""
  }
  paste0(origem, situacao_tributaria)
}

# As informações adicionais do produto: o infAdProd, o FCP e a unidade tributável, nessa ordem.
informacoes_adicionais_do_item = function(detalhe) {
  informacoes_adicionais = c(texto_pelo_caminho(detalhe, "infAdProd"), texto_do_fcp(detalhe),
                             texto_da_unidade_tributavel(detalhe))
  informacoes_adicionais = informacoes_adicionais[!is.na(informacoes_adicionais)]
  if (length(informacoes_adicionais) == 0) {
    return(NA_character_)
  }
  paste(informacoes_adicionais, collapse = " ")
}

# O NCM e a classificação tributária do IBS e da CBS, cada um entre colchetes.
identificacao_do_item = function(detalhe) {
  ncm = texto_pelo_caminho(detalhe, "prod/NCM")
  classificacao_tributaria = texto_pelo_caminho(detalhe, "imposto/IBSCBS/cClassTrib")
  identificacao = character()
  if (!is.na(ncm)) {
    identificacao = c(identificacao, paste0("[NCM ", ncm, "]"))
  }
  if (!is.na(classificacao_tributaria)) {
    identificacao = c(identificacao, paste0("[cClassTrib ", classificacao_tributaria, "]"))
  }
  if (length(identificacao) == 0) {
    return(NA_character_)
  }
  paste(identificacao, collapse = " ")
}

# As bases de cálculo do item (o item 4.3 da NT 2026.010): a do ICMS, a do IBS e da CBS (a mesma para os dois), a do IS
# e a do IPI. No item monofásico (4.4), a da monofasia: em dinheiro (ad valorem) ou em quantidade (ad rem); no IS por
# unidade de medida (4.5), também a quantidade tributável.
bases_do_item = function(detalhe) {
  base_do_icms = base_em_dinheiro_do_item(detalhe, "ICMS", "imposto/ICMS/*/vBC")
  base_do_ibs_cbs = base_em_dinheiro_do_item(detalhe, "IBS / CBS", "imposto/IBSCBS/gIBSCBS/vBC")
  bases_da_monofasia_padrao = bases_da_monofasia(detalhe, "gMonoPadrao", "MONO")
  bases_da_monofasia_por_retencao = bases_da_monofasia(detalhe, "gMonoReten", "MONO RET.")
  base_do_is = base_em_dinheiro_do_item(detalhe, "IS", "imposto/IS/vBCIS")
  quantidade_do_is = quantidade_tributavel_do_is(detalhe)
  base_do_ipi = base_em_dinheiro_do_item(detalhe, "IPI", "imposto/IPI/IPITrib/vBC")
  rbind(base_do_icms, base_do_ibs_cbs, bases_da_monofasia_padrao, bases_da_monofasia_por_retencao, base_do_is,
        quantidade_do_is, base_do_ipi)
}

nenhuma_base_do_item = function() {
  data.frame(rotulo = character(), valor = character())
}

# Uma base de cálculo em dinheiro, com o rótulo do tributo (nenhuma linha quando o XML não a traz).
base_em_dinheiro_do_item = function(detalhe, rotulo, caminho) {
  base_de_calculo = texto_pelo_caminho(detalhe, caminho)
  if (is.na(base_de_calculo)) {
    return(nenhuma_base_do_item())
  }
  data.frame(rotulo = rotulo, valor = numero_brasileiro(as.numeric(base_de_calculo)))
}

# A quantidade tributável do IS por unidade de medida (o item 4.5 da NT 2026.010), com a unidade.
quantidade_tributavel_do_is = function(detalhe) {
  if (is.na(texto_pelo_caminho(detalhe, "imposto/IS/adRemIS"))) {
    return(nenhuma_base_do_item())
  }
  quantidade_tributavel = numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "imposto/IS/qTrib")), 2, 4)
  unidade_do_is = texto_pelo_caminho(detalhe, "imposto/IS/uTrib")
  if (!is.na(unidade_do_is)) {
    quantidade_tributavel = paste(quantidade_tributavel, unidade_do_is)
  }
  data.frame(rotulo = "IS QTD.", valor = quantidade_tributavel)
}

# As bases da monofasia de um grupo (gMonoPadrao ou gMonoReten): uma linha só quando a do IBS e a da CBS são iguais.
bases_da_monofasia = function(detalhe, grupo, rotulo_da_monofasia) {
  base_do_ibs = base_da_monofasia(detalhe, "IBS", grupo)
  base_da_cbs = base_da_monofasia(detalhe, "CBS", grupo)
  if (!is.na(base_do_ibs) && identical(base_do_ibs, base_da_cbs)) {
    return(data.frame(rotulo = paste("IBS / CBS", rotulo_da_monofasia), valor = base_do_ibs))
  }
  bases_do_grupo = nenhuma_base_do_item()
  if (!is.na(base_do_ibs)) {
    bases_do_grupo = rbind(bases_do_grupo, data.frame(rotulo = paste("IBS", rotulo_da_monofasia), valor = base_do_ibs))
  }
  if (!is.na(base_da_cbs)) {
    bases_do_grupo = rbind(bases_do_grupo, data.frame(rotulo = paste("CBS", rotulo_da_monofasia), valor = base_da_cbs))
  }
  bases_do_grupo
}

# A base da monofasia de um tributo (IBS ou CBS) num grupo (gMonoPadrao ou gMonoReten), já no formato: em dinheiro na
# modalidade ad valorem, em quantidade na ad rem.
base_da_monofasia = function(detalhe, tributo, grupo) {
  if (grupo == "gMonoReten") {
    sufixo_do_campo = "Reten"
  } else {
    sufixo_do_campo = ""
  }
  em_dinheiro = texto_pelo_caminho(detalhe, paste0("imposto/IBSCBS/gIBSCBSMono/g", tributo, "MonoAdValorem/", grupo,
                                                   "/vBCMono", sufixo_do_campo))
  if (!is.na(em_dinheiro)) {
    return(numero_brasileiro(as.numeric(em_dinheiro)))
  }
  em_quantidade = texto_pelo_caminho(detalhe, paste0("imposto/IBSCBS/gIBSCBSMono/g", tributo, "MonoAdRem/", grupo,
                                                     "/qBCMono", sufixo_do_campo))
  if (!is.na(em_quantidade)) {
    return(numero_brasileiro(as.numeric(em_quantidade), 2, 4))
  }
  NA_character_
}

# As alíquotas e os valores dos tributos do item, na ordem do modelo vertical da NT 2026.010, que as põe duas a duas
# (ICMS e CBS, IBS UF e IPI, IBS município e IS); depois, os da monofasia e a alíquota específica do IS.
tributos_do_item = function(detalhe) {
  rbind(tributo_do_icms(detalhe),
        tributo_do_ibs_cbs(detalhe, "CBS", "gCBS", "pCBS", "vCBS"),
        tributo_do_ibs_cbs(detalhe, "IBS UF", "gIBSUF", "pIBSUF", "vIBSUF"),
        tributo_do_ipi(detalhe),
        tributo_do_ibs_cbs(detalhe, "IBS MUN", "gIBSMun", "pIBSMun", "vIBSMun"),
        tributo_do_is(detalhe),
        tributos_da_monofasia(detalhe),
        aliquota_especifica_do_is(detalhe))
}

nenhum_tributo_do_item = function() {
  data.frame(rotulo = character(), aliquota = character(), valor = character(), linha_inteira = logical())
}

tributo_do_icms = function(detalhe) {
  aliquota_do_icms = texto_pelo_caminho(detalhe, "imposto/ICMS/*/pICMS")
  valor_do_icms = texto_pelo_caminho(detalhe, "imposto/ICMS/*/vICMS")
  if (is.na(aliquota_do_icms) && is.na(valor_do_icms)) {
    return(nenhum_tributo_do_item())
  }
  data.frame(rotulo = "ICMS", aliquota = texto_do_percentual(aliquota_do_icms),
             valor = numero_brasileiro(as.numeric(valor_do_icms)), linha_inteira = FALSE)
}

# A CBS, o IBS da UF ou o do município: a alíquota é a efetiva quando há redução (o gRed).
tributo_do_ibs_cbs = function(detalhe, rotulo, grupo, campo_da_aliquota, campo_do_valor) {
  caminho_do_grupo = paste0("imposto/IBSCBS/gIBSCBS/", grupo, "/")
  valor_do_tributo = texto_pelo_caminho(detalhe, paste0(caminho_do_grupo, campo_do_valor))
  if (is.na(valor_do_tributo)) {
    return(nenhum_tributo_do_item())
  }
  aliquota_do_tributo = texto_pelo_caminho(detalhe, paste0(caminho_do_grupo, "gRed/pAliqEfet"))
  if (is.na(aliquota_do_tributo)) {
    aliquota_do_tributo = texto_pelo_caminho(detalhe, paste0(caminho_do_grupo, campo_da_aliquota))
  }
  data.frame(rotulo = rotulo, aliquota = texto_do_percentual(aliquota_do_tributo),
             valor = numero_brasileiro(as.numeric(valor_do_tributo)), linha_inteira = FALSE)
}

# O IPI: a alíquota em percentual ou, na tributação por unidade, o valor por unidade, sem o "%".
tributo_do_ipi = function(detalhe) {
  valor_do_ipi = texto_pelo_caminho(detalhe, "imposto/IPI/IPITrib/vIPI")
  if (is.na(valor_do_ipi)) {
    return(nenhum_tributo_do_item())
  }
  aliquota_do_ipi = texto_pelo_caminho(detalhe, "imposto/IPI/IPITrib/pIPI")
  if (is.na(aliquota_do_ipi)) {
    aliquota_impressa = numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "imposto/IPI/IPITrib/vUnid")), 2, 4)
  } else {
    aliquota_impressa = texto_do_percentual(aliquota_do_ipi)
  }
  data.frame(rotulo = "IPI", aliquota = aliquota_impressa, valor = numero_brasileiro(as.numeric(valor_do_ipi)),
             linha_inteira = FALSE)
}

tributo_do_is = function(detalhe) {
  valor_do_is = texto_pelo_caminho(detalhe, "imposto/IS/vIS")
  if (is.na(valor_do_is)) {
    return(nenhum_tributo_do_item())
  }
  data.frame(rotulo = "IS", aliquota = texto_do_percentual(texto_pelo_caminho(detalhe, "imposto/IS/pIS")),
             valor = numero_brasileiro(as.numeric(valor_do_is)), linha_inteira = FALSE)
}

# A alíquota específica do IS por unidade de medida (o item 4.5): à parte da percentual, com a unidade tributável.
aliquota_especifica_do_is = function(detalhe) {
  especifica_do_is = texto_pelo_caminho(detalhe, "imposto/IS/adRemIS")
  if (is.na(especifica_do_is)) {
    return(nenhum_tributo_do_item())
  }
  aliquota_impressa = numero_brasileiro(as.numeric(especifica_do_is), 2, 4)
  unidade_do_is = texto_pelo_caminho(detalhe, "imposto/IS/uTrib")
  if (!is.na(unidade_do_is)) {
    aliquota_impressa = paste0(aliquota_impressa, "/", unidade_do_is)
  }
  data.frame(rotulo = "IS ESP.", aliquota = aliquota_impressa, valor = "", linha_inteira = FALSE)
}

# Os tributos do item monofásico (o grupo gIBSCBSMono, item 4.4 da NT 2026.010), da tributação padrão e da sujeita a
# retenção: na ad valorem, o IBS da UF e o do município e a CBS, com a alíquota em "%"; na ad rem, o IBS e a CBS, com a
# alíquota por unidade de medida.
tributos_da_monofasia = function(detalhe) {
  rbind(
    tributo_da_monofasia(detalhe, "CBS MONO", "gCBSMonoAdValorem/gMonoPadrao/pAliqMonoCBS",
                         "gCBSMonoAdValorem/gMonoPadrao/vCBSMono", FALSE),
    tributo_da_monofasia(detalhe, "CBS MONO", "gCBSMonoAdRem/gMonoPadrao/adRemCBS", "gCBSMonoAdRem/gMonoPadrao/vCBSMono",
                         TRUE),
    tributo_da_monofasia(detalhe, "IBS UF MONO", "gIBSMonoAdValorem/gMonoPadrao/pAliqMonoUF",
                         "gIBSMonoAdValorem/gMonoPadrao/vIBSMonoUF", FALSE),
    tributo_da_monofasia(detalhe, "IBS MONO", "gIBSMonoAdRem/gMonoPadrao/adRemIBS", "gIBSMonoAdRem/gMonoPadrao/vIBSMono",
                         TRUE),
    tributo_da_monofasia(detalhe, "IBS MUN MONO", "gIBSMonoAdValorem/gMonoPadrao/pAliqMonoMun",
                         "gIBSMonoAdValorem/gMonoPadrao/vIBSMonoMun", FALSE),
    tributo_da_monofasia(detalhe, "CBS MONO RET.", "gCBSMonoAdValorem/gMonoReten/pAliqMonoReten",
                         "gCBSMonoAdValorem/gMonoReten/vCBSMonoReten", FALSE),
    tributo_da_monofasia(detalhe, "CBS MONO RET.", "gCBSMonoAdRem/gMonoReten/adRemCBSReten",
                         "gCBSMonoAdRem/gMonoReten/vCBSMonoReten", TRUE),
    tributo_da_monofasia(detalhe, "IBS MONO RET.", "gIBSMonoAdValorem/gMonoReten/pAliqMonoReten",
                         "gIBSMonoAdValorem/gMonoReten/vIBSMonoReten", FALSE),
    tributo_da_monofasia(detalhe, "IBS MONO RET.", "gIBSMonoAdRem/gMonoReten/adRemIBSReten",
                         "gIBSMonoAdRem/gMonoReten/vIBSMonoReten", TRUE)
  )
}

# Um tributo da monofasia, pelos caminhos dentro do gIBSCBSMono (nenhuma linha quando o XML não traz o valor).
tributo_da_monofasia = function(detalhe, rotulo, caminho_da_aliquota, caminho_do_valor, aliquota_por_unidade) {
  valor_da_monofasia = texto_pelo_caminho(detalhe, paste0("imposto/IBSCBS/gIBSCBSMono/", caminho_do_valor))
  if (is.na(valor_da_monofasia)) {
    return(nenhum_tributo_do_item())
  }
  aliquota_da_monofasia = texto_pelo_caminho(detalhe, paste0("imposto/IBSCBS/gIBSCBSMono/", caminho_da_aliquota))
  if (aliquota_por_unidade) {
    aliquota_impressa = numero_brasileiro(as.numeric(aliquota_da_monofasia), 2, 4)
  } else {
    aliquota_impressa = texto_do_percentual(aliquota_da_monofasia)
  }
  data.frame(rotulo = rotulo, aliquota = aliquota_impressa, valor = numero_brasileiro(as.numeric(valor_da_monofasia)),
             linha_inteira = TRUE)
}

# A alíquota em percentual, com até 4 casas e o "%" (vazia quando o XML não a traz).
texto_do_percentual = function(aliquota) {
  if (is.na(aliquota)) {
    return("")
  }
  paste0(numero_brasileiro(as.numeric(aliquota), 2, 4), "%")
}

# O FCP do item, com os campos que o item 3.1.7 do manual manda imprimir nas informações adicionais do produto.
texto_do_fcp = function(detalhe) {
  campos = c("vBCFCP", "pFCP", "vFCP", "vBCFCPST", "pFCPST", "vFCPST")
  partes = character()
  for (campo in campos) {
    valor = texto_pelo_caminho(detalhe, paste0("imposto/ICMS/*/", campo))
    if (!is.na(valor)) {
      casas_maximas = if (startsWith(campo, "p")) 4 else 2
      partes = c(partes, paste0(campo, ": ", numero_brasileiro(as.numeric(valor), 2, casas_maximas)))
    }
  }
  if (length(partes) == 0) NA_character_ else paste(partes, collapse = " ")
}

# Quando o valor unitário tributável é diferente do comercial, as duas informações vão no DANFE (o item 3.1.7): a
# comercial nas colunas, a tributável nas informações adicionais do produto.
texto_da_unidade_tributavel = function(detalhe) {
  comercial = as.numeric(texto_pelo_caminho(detalhe, "prod/vUnCom"))
  tributavel = as.numeric(texto_pelo_caminho(detalhe, "prod/vUnTrib"))
  if (is.na(tributavel) || is.na(comercial) || tributavel == comercial) {
    return(NA_character_)
  }
  paste0("Unid. trib.: ", texto_pelo_caminho(detalhe, "prod/uTrib"), " Qtde. trib.: ",
         numero_brasileiro(as.numeric(texto_pelo_caminho(detalhe, "prod/qTrib")), 2, 4), " Valor unit. trib.: ",
         numero_brasileiro(tributavel, 2, 10))
}

# O quadro da fatura (o item 3.3.2: ele pode ser reduzido, desde que traga todos os dados das tags): a fatura (número
# e valores) e as duplicatas, em duas linhas de 9 pontos; o que não cabe vai para as informações complementares.
linhas_da_fatura = function(nota) {
  fatura = c(rotulo_da_fatura("FATURA", nota$fatura), rotulo_da_fatura("VALOR ORIGINAL", nota$fatura_valor_original, TRUE),
             rotulo_da_fatura("DESCONTO", nota$fatura_desconto, TRUE),
             rotulo_da_fatura("VALOR L\u00cdQUIDO", nota$fatura_valor_liquido, TRUE))
  pedacos = c(if (all(is.na(fatura))) character() else paste(fatura[!is.na(fatura)], collapse = "  "), nota$duplicatas)
  linhas = character()
  atual = ""
  posicao = 1
  while (posicao <= length(pedacos) && length(linhas) < 2) {
    candidata = if (atual == "") pedacos[posicao] else paste(atual, pedacos[posicao], sep = "   |   ")
    if (atual == "" || largura_do_texto(candidata, 9) <= 20.37) {
      atual = candidata
      posicao = posicao + 1
    } else {
      linhas = c(linhas, atual)
      atual = ""
    }
  }
  if (atual != "" && length(linhas) < 2) {
    linhas = c(linhas, atual)
  }
  sobra = if (posicao <= length(pedacos)) pedacos[posicao:length(pedacos)] else character()
  list(linhas = linhas, sobra = sobra)
}

rotulo_da_fatura = function(rotulo, valor, dinheiro = FALSE) {
  if (is.na(valor)) {
    return(NA_character_)
  }
  paste(rotulo, if (dinheiro) numero_brasileiro(as.numeric(valor)) else valor)
}

# O código de barras adicional "Dados da NF-e" da contingência em formulário de segurança (o item 3.9.2): a UF do
# destinatário (99 no exterior), a forma de emissão, o CNPJ ou CPF dele (zeros no exterior), o valor da nota em
# centavos, se há ICMS próprio e ICMS ST destacados (1 sim, 2 não), o dia da emissão e o dígito, calculado como o da
# chave.
dados_da_nfe_em_contingencia = function(nota) {
  uf = nota$destinatario_uf_do_endereco
  codigo_da_uf = if (is.na(uf) || uf == "EX") "99" else names(UF_PELO_CODIGO)[match(uf, UF_PELO_CODIGO)]
  documento = if (is.na(uf) || uf == "EX" || is.na(nota$destinatario_documento)) strrep("0", 14) else
    paste0(strrep("0", 14 - nchar(nota$destinatario_documento)), nota$destinatario_documento)
  centavos = formatC(round(as.numeric(nota$valor_nota) * 100), format = "f", digits = 0, width = 14, flag = "0")
  icms_proprio = if (!is.na(nota$valor_icms) && as.numeric(nota$valor_icms) > 0) "1" else "2"
  icms_st = if (!is.na(nota$valor_st) && as.numeric(nota$valor_st) > 0) "1" else "2"
  dia = substr(nota$emissao, 9, 10)
  sem_digito = paste0(codigo_da_uf, nota$tipo_emissao, documento, centavos, icms_proprio, icms_st, dia)
  algarismos = as.integer(strsplit(sem_digito, "")[[1]])
  pesos = rev(rep(2:9, length.out = length(algarismos)))
  paste0(sem_digito, digito_modulo_11(sum(algarismos * pesos)))
}

# Se algum dos valores existe e não é zero: os campos condicionais da NT 2026.010 (item 4.6) só aparecem assim (o vFCP
# e o vFCPST são obrigatórios no total, e vêm zerados na nota que não os tem).
algum_valor_diferente_de_zero = function(valores_do_xml) {
  valores_em_numero = suppressWarnings(as.numeric(valores_do_xml))
  any(!is.na(valores_em_numero) & valores_em_numero != 0)
}

# Onde começa cada quadro da primeira folha, de cima para baixo, na ordem do modelo vertical da NT 2026.010: o
# destinatário, a fatura (quando a nota a tem), os totais dos produtos e da nota, os do ICMS e do IPI (com a linha do
# FCP e a do ICMS monofásico quando a nota as tem), os do IBS, da CBS e do IS (com a linha da monofasia quando a nota a
# tem), o ISSQN (quando a nota o tem), o transportador e os produtos, que ficam com o espaço até os dados adicionais.
geometria_da_primeira_folha = function(nota) {
  tem_fatura = !all(is.na(c(nota$fatura, nota$fatura_valor_original, nota$fatura_desconto, nota$fatura_valor_liquido))) ||
    length(nota$duplicatas) > 0
  tem_fcp = algum_valor_diferente_de_zero(c(nota$valor_fcp, nota$valor_fcp_st, nota$valor_difal, nota$valor_fcp_uf_destino))
  tem_icms_monofasico = algum_valor_diferente_de_zero(c(nota$base_icms_monofasico, nota$valor_icms_monofasico,
                                                        nota$base_icms_monofasico_retencao, nota$valor_icms_monofasico_retencao))
  tem_issqn = !is.na(nota$servicos)
  y = FIM_DO_CABECALHO
  topo_do_destinatario = y
  y = y + ESPACO_DO_TITULO_DO_QUADRO + 3 * ALTURA_DA_LINHA_DE_CAMPOS
  topo_da_fatura = NA
  if (tem_fatura) {
    topo_da_fatura = y
    y = y + ESPACO_DO_TITULO_DO_QUADRO + ALTURA_DA_LINHA_DE_CAMPOS
  }
  topo_dos_totais = y
  y = y + ESPACO_DO_TITULO_DO_QUADRO + 2 * ALTURA_DA_LINHA_DE_CAMPOS
  topo_do_icms = y
  y = y + ESPACO_DO_TITULO_DO_QUADRO + (1 + tem_fcp + tem_icms_monofasico) * ALTURA_DA_LINHA_DE_CAMPOS
  topo_do_ibs = y
  y = y + ESPACO_DO_TITULO_DO_QUADRO + (1 + nota$tem_grupo_monofasico) * ALTURA_DA_LINHA_DE_CAMPOS
  topo_do_issqn = NA
  if (tem_issqn) {
    topo_do_issqn = y
    y = y + ESPACO_DO_TITULO_DO_QUADRO + ALTURA_DA_LINHA_DE_CAMPOS
  }
  topo_do_transporte = y
  y = y + ESPACO_DO_TITULO_DO_QUADRO + 3 * ALTURA_DA_LINHA_DE_CAMPOS
  topo_dos_produtos = y + ESPACO_DO_TITULO_DO_QUADRO
  list(topo_do_destinatario = topo_do_destinatario, topo_da_fatura = topo_da_fatura, topo_dos_totais = topo_dos_totais,
       topo_do_icms = topo_do_icms, tem_fcp = tem_fcp, tem_icms_monofasico = tem_icms_monofasico, topo_do_ibs = topo_do_ibs,
       topo_do_issqn = topo_do_issqn, topo_do_transporte = topo_do_transporte, topo_dos_produtos = topo_dos_produtos,
       altura_dos_produtos = FIM_DOS_PRODUTOS_NA_PRIMEIRA_FOLHA - topo_dos_produtos)
}

# A largura do campo das informações complementares: com o QR Code, os dados adicionais dividem a largura em três.
largura_das_informacoes_complementares = function(nota) {
  if (is.na(nota$qrcode)) {
    return(12.95)
  }
  9.65
}

# As linhas do quadro dos produtos: cada item ocupa as linhas da coluna que mais precisa (a descrição quebrada, as
# bases, os pares de alíquotas e de valores), e cada linha diz o item, a posição dentro dele e o texto da descrição.
# As informações complementares que não cabem no campo delas vêm depois, numa folha adicional.
linhas_dos_produtos_do_danfe = function(itens) {
  largura_da_descricao = COLUNAS_DOS_PRODUTOS_DO_DANFE$largura[COLUNAS_DOS_PRODUTOS_DO_DANFE$coluna == "descricao"] - 0.1
  linhas_de_cada_item = list()
  for (numero_do_item in seq_along(itens)) {
    item = itens[[numero_do_item]]
    textos_da_descricao = c(quebrar_texto(item$descricao, largura_da_descricao, TAMANHO_DOS_PRODUTOS),
                            quebrar_texto(item$adicionais, largura_da_descricao, TAMANHO_DOS_PRODUTOS),
                            quebrar_texto(item$identificacao, largura_da_descricao, TAMANHO_DOS_PRODUTOS))
    linhas_dos_tributos = 0
    if (nrow(item$posicoes_dos_tributos) > 0) {
      linhas_dos_tributos = max(item$posicoes_dos_tributos$linha)
    }
    linhas_do_item = max(1, length(textos_da_descricao), nrow(item$cst_cfop), length(item$quantidade), nrow(item$bases),
                         linhas_dos_tributos)
    textos_da_descricao = c(textos_da_descricao, rep("", linhas_do_item - length(textos_da_descricao)))
    linhas_de_cada_item[[numero_do_item]] = data.frame(item = numero_do_item, linha = seq_len(linhas_do_item),
                                                       primeira = seq_len(linhas_do_item) == 1, texto = textos_da_descricao)
  }
  if (length(linhas_de_cada_item) == 0) {
    return(data.frame(item = integer(), linha = integer(), primeira = logical(), texto = character()))
  }
  do.call(rbind, linhas_de_cada_item)
}

# Divide as linhas dos produtos em folhas, sem partir um item entre duas (só o que não cabe nem numa folha inteira das
# outras é partido), e põe as informações complementares que sobram na última. Cada folha diz as linhas dos produtos e
# as das informações.
paginar_o_danfe = function(nota) {
  geometria = geometria_da_primeira_folha(nota)
  linhas_dos_produtos = linhas_dos_produtos_do_danfe(nota$itens_do_quadro)
  cabe_na_primeira = max(0, floor((geometria$altura_dos_produtos - 0.45) / ALTURA_DA_LINHA_DOS_PRODUTOS))
  cabe_nas_outras = floor((ALTURA_DO_A4 - 0.3 - TOPO_DOS_PRODUTOS_NAS_OUTRAS_FOLHAS - 0.45) / ALTURA_DA_LINHA_DOS_PRODUTOS)
  linhas_das_informacoes = quebrar_texto(texto_das_informacoes_complementares(nota),
                                         largura_das_informacoes_complementares(nota) - 0.15, TAMANHO_DOS_PRODUTOS)
  cabe_nas_informacoes = floor((ALTURA_DOS_DADOS_ADICIONAIS - 0.3) / ALTURA_DA_LINHA_DOS_PRODUTOS)
  sobra_das_informacoes = character()
  if (length(linhas_das_informacoes) > cabe_nas_informacoes) {
    sobra_das_informacoes = linhas_das_informacoes[-seq_len(cabe_nas_informacoes - 1)]
    linhas_das_informacoes = c(linhas_das_informacoes[seq_len(cabe_nas_informacoes - 1)], "(CONTINUA NA FOLHA SEGUINTE)")
  }
  folhas = list()
  primeira_linha_da_folha = 1
  linhas_que_cabem_na_folha = cabe_na_primeira
  while (primeira_linha_da_folha <= nrow(linhas_dos_produtos) || length(folhas) == 0) {
    ultima_linha_da_folha = min(nrow(linhas_dos_produtos), primeira_linha_da_folha + linhas_que_cabem_na_folha - 1)
    item_continua_na_folha_seguinte = ultima_linha_da_folha < nrow(linhas_dos_produtos) &&
      !linhas_dos_produtos$primeira[ultima_linha_da_folha + 1]
    if (ultima_linha_da_folha >= primeira_linha_da_folha && item_continua_na_folha_seguinte) {
      comeco_do_item = max(which(linhas_dos_produtos$primeira[primeira_linha_da_folha:ultima_linha_da_folha])) +
        primeira_linha_da_folha - 1
      linhas_do_item = sum(linhas_dos_produtos$item == linhas_dos_produtos$item[comeco_do_item])
      if (comeco_do_item > primeira_linha_da_folha) {
        # O item que começa no meio da folha e não cabe inteiro vai para a seguinte.
        ultima_linha_da_folha = comeco_do_item - 1
      } else if (linhas_que_cabem_na_folha < cabe_nas_outras && linhas_do_item <= cabe_nas_outras) {
        # Na primeira folha, a que tem menos espaço, o item que começa no topo e não cabe nela vai inteiro para a
        # seguinte, quando cabe numa folha das outras.
        ultima_linha_da_folha = primeira_linha_da_folha - 1
      }
    }
    linhas_da_folha = linhas_dos_produtos[seq_len(max(0, ultima_linha_da_folha - primeira_linha_da_folha + 1)) +
                                            primeira_linha_da_folha - 1, , drop = FALSE]
    folhas[[length(folhas) + 1]] = list(linhas = linhas_da_folha, informacoes = character(), continuacao = character())
    primeira_linha_da_folha = max(primeira_linha_da_folha, ultima_linha_da_folha + 1)
    linhas_que_cabem_na_folha = cabe_nas_outras
    if (nrow(linhas_dos_produtos) == 0) {
      break
    }
  }
  folhas[[1]]$informacoes = linhas_das_informacoes
  # A continuação vai no fim da última folha dos itens (a primeira tem o campo próprio) e, o que não couber, em folhas
  # só dela; cada uma perde duas linhas para o título.
  if (length(sobra_das_informacoes) > 0 && length(folhas) > 1) {
    linhas_livres = cabe_nas_outras - nrow(folhas[[length(folhas)]]$linhas) - 2
    if (linhas_livres > 0) {
      folhas[[length(folhas)]]$continuacao = utils::head(sobra_das_informacoes, linhas_livres)
      sobra_das_informacoes = sobra_das_informacoes[-seq_len(min(linhas_livres, length(sobra_das_informacoes)))]
    }
  }
  while (length(sobra_das_informacoes) > 0) {
    linhas_da_continuacao = cabe_nas_outras - 2
    folhas[[length(folhas) + 1]] = list(linhas = linhas_dos_produtos[0, , drop = FALSE], informacoes = character(),
                                        continuacao = utils::head(sobra_das_informacoes, linhas_da_continuacao))
    sobra_das_informacoes = sobra_das_informacoes[-seq_len(min(linhas_da_continuacao, length(sobra_das_informacoes)))]
  }
  folhas
}

# O conteúdo do campo das informações complementares: as de interesse do Fisco e as do contribuinte.
texto_das_informacoes_complementares = function(nota) {
  contingencia = NA_character_
  if (nota$tipo_emissao %in% c("2", "5") || (identical(nota$tipo_emissao, "4") && is.na(nota$protocolo))) {
    contingencia = paste0("EMITIDA EM CONTING\u00caNCIA (", FORMAS_DE_CONTINGENCIA_DO_DANFE[[nota$tipo_emissao]], ")")
  }
  duplicatas = if (length(nota$quadro_da_fatura$sobra) == 0) NA_character_ else
    paste0("DUPLICATAS (CONTINUA\u00c7\u00c3O DO QUADRO DA FATURA): ", paste(nota$quadro_da_fatura$sobra, collapse = " | "))
  partes = c(contingencia, nota$informacoes_fisco, nota$informacoes_complementares, duplicatas)
  paste(partes[!is.na(partes)], collapse = "; ")
}

desenhar_pagina_do_danfe = function(nota, pagina, numero, total) {
  if (identical(nota$ambiente, "2")) {
    desenhar_marca_de_homologacao()
  }
  if (numero == 1) {
    desenhar_canhoto_do_danfe(nota)
  }
  desenhar_cabecalho_do_danfe(nota, numero, total)
  if (numero == 1) {
    geometria = geometria_da_primeira_folha(nota)
    desenhar_destinatario_do_danfe(nota, geometria$topo_do_destinatario)
    desenhar_totais_e_transporte_do_danfe(nota, geometria)
    desenhar_produtos_do_danfe(nota, pagina, geometria$topo_dos_produtos, geometria$altura_dos_produtos)
    desenhar_dados_adicionais_do_danfe(nota, pagina)
  } else {
    desenhar_produtos_do_danfe(nota, pagina, TOPO_DOS_PRODUTOS_NAS_OUTRAS_FOLHAS,
                               ALTURA_DO_A4 - 0.3 - TOPO_DOS_PRODUTOS_NAS_OUTRAS_FOLHAS)
  }
}

desenhar_canhoto_do_danfe = function(nota) {
  recebemos = paste0("RECEBEMOS DE ", toupper(nota$emitente_nome),
                     " OS PRODUTOS E/OU SERVI\u00c7OS CONSTANTES DA NOTA FISCAL ELETR\u00d4NICA INDICADA AO LADO")
  desenhar_caixa(0.25, 0.42, 16.10, 0.85, conteudo = utils::head(quebrar_texto(recebemos, 15.9, 6), 3), tamanho_do_conteudo = 6)
  desenhar_caixa(16.35, 0.42, 4.50, 1.70, conteudo = c("NF-e", paste0("N\u00ba ", numero_da_nota_formatado(nota$numero)),
                                                       paste0("S\u00c9RIE ", sprintf("%03d", as.integer(nota$serie)))),
                 tamanho_do_conteudo = 10, negrito = TRUE, alinhamento = "centre")
  desenhar_caixa(0.25, 1.27, 4.10, 0.85, titulo = "DATA DE RECEBIMENTO")
  desenhar_caixa(4.35, 1.27, 12.00, 0.85, titulo = "IDENTIFICA\u00c7\u00c3O E ASSINATURA DO RECEBEDOR")
  desenhar_linha(0.25, 2.33, 20.82, 2.33, tracejada = TRUE)
}

# O número da nota com os pontos de milhar (000.000.001).
numero_da_nota_formatado = function(numero) {
  texto = sprintf("%09d", as.integer(numero))
  paste(substr(texto, 1, 3), substr(texto, 4, 6), substr(texto, 7, 9), sep = ".")
}

# O cabeçalho que se repete em toda folha: o emitente, o quadro do DANFE, o código de barras, a chave, a consulta e o
# protocolo, a natureza da operação, as inscrições e a linha do CRT com o tipo de regime de apuração do IBS e da CBS,
# reservado (o item 4.2 da NT 2026.010).
desenhar_cabecalho_do_danfe = function(nota, numero, total) {
  endereco = paste0(nota$emitente_logradouro, ", ", nota$emitente_numero,
                    ifelse(is.na(nota$emitente_complemento), "", paste0(" - ", nota$emitente_complemento)))
  linhas_do_emitente = c(quebrar_texto(toupper(nota$emitente_nome), 9.8, 12, TRUE))
  desenhar_caixa(0.25, 2.54, 10.00, 3.92, titulo = "IDENTIFICA\u00c7\u00c3O DO EMITENTE")
  desenhar_caixa(0.25, 2.80, 10.00, 1.4, conteudo = linhas_do_emitente, tamanho_do_conteudo = 12, negrito = TRUE,
                 alinhamento = "centre", borda = FALSE)
  desenhar_caixa(0.25, 4.30, 10.00, 2.0, conteudo = c(
    quebrar_texto(endereco, 9.8, 8, TRUE),
    paste0(nota$emitente_bairro, " - ", cep_formatado(nota$emitente_cep)),
    paste0(nota$emitente_municipio, " - ", nota$emitente_uf, ifelse(is.na(nota$emitente_fone), "", paste0(" - FONE: ", nota$emitente_fone)))
  ), tamanho_do_conteudo = 8, negrito = TRUE, alinhamento = "centre", borda = FALSE)
  desenhar_caixa(10.25, 2.54, 2.54, 3.92)
  # O "DANFE" com 12 pontos; a identificação e a entrada ou saída com 8; o número, a série e a folha com 10, em negrito
  # (o item 3.7.4 do manual).
  desenhar_texto("DANFE", 11.52, 2.62, tamanho = 12, negrito = TRUE, alinhamento = "centre")
  linhas_da_identificacao = c("DOCUMENTO", "AUXILIAR DA", "NOTA FISCAL", "ELETR\u00d4NICA")
  for (posicao in seq_along(linhas_da_identificacao)) {
    desenhar_texto(linhas_da_identificacao[posicao], 11.52, 3.02 + (posicao - 1) * 0.30, tamanho = 8, alinhamento = "centre")
  }
  desenhar_texto("0 - ENTRADA", 10.35, 4.30, tamanho = 8)
  desenhar_texto("1 - SA\u00cdDA", 10.35, 4.62, tamanho = 8)
  desenhar_caixa(12.17, 4.30, 0.50, 0.55, conteudo = nota$tipo_operacao, tamanho_do_conteudo = 10, negrito = TRUE,
                 alinhamento = "centre")
  desenhar_texto(paste0("N\u00ba ", numero_da_nota_formatado(nota$numero)), 11.52, 5.02, tamanho = 10, negrito = TRUE,
                 alinhamento = "centre")
  desenhar_texto(paste0("S\u00c9RIE ", sprintf("%03d", as.integer(nota$serie))), 11.52, 5.42, tamanho = 10, negrito = TRUE,
                 alinhamento = "centre")
  desenhar_texto(sprintf("FOLHA %d/%d", numero, total), 11.52, 5.82, tamanho = 10, negrito = TRUE, alinhamento = "centre")
  desenhar_caixa(12.79, 2.54, 8.00, 1.48)
  desenhar_codigo_de_barras(nota$chave, 12.99, 2.78, 7.60, 1.00)
  desenhar_caixa(12.79, 4.02, 8.00, 0.85, titulo = "CHAVE DE ACESSO", conteudo = chave_em_blocos(nota$chave),
                 tamanho_do_conteudo = 8, negrito = TRUE, alinhamento = "centre")
  formulario_de_seguranca = nota$tipo_emissao %in% c("2", "5")
  epec_sem_autorizacao = identical(nota$tipo_emissao, "4") && is.na(nota$protocolo)
  if (formulario_de_seguranca) {
    dados_da_nfe = dados_da_nfe_em_contingencia(nota)
    desenhar_caixa(12.79, 4.87, 8.00, 1.59)
    desenhar_codigo_de_barras(dados_da_nfe, 12.99, 5.10, 7.60, 1.00)
  } else if (epec_sem_autorizacao) {
    desenhar_caixa(12.79, 4.87, 8.00, 1.59, conteudo = c("Consulta de autenticidade no portal da NF-e",
                                                         "www.nfe.fazenda.gov.br/portal"),
                   tamanho_do_conteudo = 8, alinhamento = "centre")
  } else {
    desenhar_caixa(12.79, 4.87, 8.00, 1.59, conteudo = c(
      "Consulta de autenticidade no portal nacional da NF-e", "www.nfe.fazenda.gov.br/portal ou no site da Sefaz Autorizadora"
    ), tamanho_do_conteudo = 8, alinhamento = "centre")
  }
  desenhar_caixa(0.25, 6.46, 12.54, 0.85, titulo = "NATUREZA DA OPERA\u00c7\u00c3O", conteudo = nota$natureza,
                 tamanho_do_conteudo = 9)
  titulo_do_campo_2 = "PROTOCOLO DE AUTORIZA\u00c7\u00c3O DE USO"
  protocolo = if (is.na(nota$protocolo)) NA_character_ else
    paste(nota$protocolo, data_do_xml(nota$autorizacao), hora_do_xml(nota$autorizacao))
  if (formulario_de_seguranca) {
    titulo_do_campo_2 = "DADOS DA NF-E"
    protocolo = chave_em_blocos(dados_da_nfe)
  } else if (epec_sem_autorizacao) {
    titulo_do_campo_2 = "PROTOCOLO DE AUTORIZA\u00c7\u00c3O DO EPEC"
    protocolo = nota$protocolo_epec
  }
  desenhar_caixa(12.79, 6.46, 8.00, 0.85, titulo = titulo_do_campo_2, conteudo = protocolo,
                 tamanho_do_conteudo = 9, negrito = TRUE, alinhamento = "centre")
  desenhar_caixa(0.25, 7.31, 6.86, 0.85, titulo = "INSCRI\u00c7\u00c3O ESTADUAL", conteudo = nota$emitente_ie, tamanho_do_conteudo = 9)
  desenhar_caixa(7.11, 7.31, 6.86, 0.85, titulo = "INSCRI\u00c7\u00c3O ESTADUAL DO SUBST. TRIBUT\u00c1RIO",
                 conteudo = nota$emitente_iest, tamanho_do_conteudo = 9)
  desenhar_caixa(13.97, 7.31, 6.86, 0.85, titulo = "CNPJ / CPF", conteudo = documento_formatado(nota$emitente_documento),
                 tamanho_do_conteudo = 9)
  texto_do_crt = nota$emitente_crt
  if (!is.na(nota$emitente_crt) && nota$emitente_crt %in% names(TEXTOS_DO_CRT)) {
    texto_do_crt = TEXTOS_DO_CRT[[nota$emitente_crt]]
  }
  desenhar_caixa(0.25, 8.16, 12.54, 0.85, titulo = "C\u00d3DIGO DO REGIME TRIBUT\u00c1RIO", conteudo = texto_do_crt,
                 tamanho_do_conteudo = 9)
  desenhar_caixa(12.79, 8.16, 8.03, 0.85, titulo = "TIPO DE REGIME DE APURA\u00c7\u00c3O DO IBS E DA CBS")
}

desenhar_destinatario_do_danfe = function(nota, topo) {
  desenhar_texto("DESTINAT\u00c1RIO / REMETENTE", 0.25, topo + 0.04, tamanho = 6, negrito = TRUE)
  linha_1 = topo + ESPACO_DO_TITULO_DO_QUADRO
  linha_2 = linha_1 + ALTURA_DA_LINHA_DE_CAMPOS
  linha_3 = linha_2 + ALTURA_DA_LINHA_DE_CAMPOS
  endereco = paste0(nota$destinatario_logradouro, ifelse(is.na(nota$destinatario_numero), "", paste0(", ", nota$destinatario_numero)),
                    ifelse(is.na(nota$destinatario_complemento), "", paste0(" - ", nota$destinatario_complemento)))
  if (is.na(nota$destinatario_logradouro)) {
    endereco = NA
  }
  desenhar_caixa(0.25, linha_1, 12.32, 0.85, titulo = "NOME / RAZ\u00c3O SOCIAL", conteudo = nota$destinatario_nome,
                 tamanho_do_conteudo = 9)
  desenhar_caixa(12.57, linha_1, 5.33, 0.85, titulo = "CNPJ / CPF", conteudo = documento_formatado(nota$destinatario_documento),
                 tamanho_do_conteudo = 9, negrito = TRUE)
  desenhar_caixa(17.90, linha_1, 2.92, 0.85, titulo = "DATA DA EMISS\u00c3O", conteudo = data_do_xml(nota$emissao),
                 tamanho_do_conteudo = 9)
  desenhar_caixa(0.25, linha_2, 10.16, 0.85, titulo = "ENDERE\u00c7O",
                 conteudo = endereco, tamanho_do_conteudo = 9)
  desenhar_caixa(10.41, linha_2, 4.83, 0.85, titulo = "BAIRRO / DISTRITO", conteudo = nota$destinatario_bairro,
                 tamanho_do_conteudo = 9)
  desenhar_caixa(15.24, linha_2, 2.67, 0.85, titulo = "CEP", conteudo = cep_formatado(nota$destinatario_cep), tamanho_do_conteudo = 9)
  desenhar_caixa(17.91, linha_2, 2.91, 0.85, titulo = "DATA DA SA\u00cdDA / ENTRADA", conteudo = data_do_xml(nota$saida),
                 tamanho_do_conteudo = 9, negrito = TRUE)
  desenhar_caixa(0.25, linha_3, 7.11, 0.85, titulo = "MUNIC\u00cdPIO", conteudo = nota$destinatario_municipio, tamanho_do_conteudo = 9)
  desenhar_caixa(7.36, linha_3, 4.06, 0.85, titulo = "FONE / FAX", conteudo = nota$destinatario_fone, tamanho_do_conteudo = 9)
  desenhar_caixa(11.42, linha_3, 1.14, 0.85, titulo = "UF", conteudo = nota$destinatario_uf, tamanho_do_conteudo = 9)
  desenhar_caixa(12.56, linha_3, 5.33, 0.85, titulo = "INSCRI\u00c7\u00c3O ESTADUAL", conteudo = nota$destinatario_ie,
                 tamanho_do_conteudo = 9)
  hora = if (!is.na(nota$hora_saida)) nota$hora_saida else hora_do_xml(nota$saida)
  desenhar_caixa(17.89, linha_3, 2.93, 0.85, titulo = "HORA DA SA\u00cdDA / ENTRADA", conteudo = hora, tamanho_do_conteudo = 9,
                 negrito = TRUE)
}

# Uma linha de campos de valor, de larguras iguais, ocupando a largura do quadro (20,57 cm): cada campo com o título e
# o valor em dinheiro à direita (ou já formatado, quando vem com o formato).
desenhar_linha_de_valores = function(y, titulos, valores, ja_formatados = FALSE, negrito = FALSE) {
  largura_do_campo = 20.57 / length(titulos)
  for (posicao in seq_along(titulos)) {
    if (ja_formatados) {
      valor_impresso = valores[posicao]
    } else {
      valor_impresso = numero_brasileiro(as.numeric(valores[posicao]))
    }
    desenhar_caixa(0.25 + (posicao - 1) * largura_do_campo, y, largura_do_campo, ALTURA_DA_LINHA_DE_CAMPOS,
                   titulo = titulos[posicao], conteudo = valor_impresso, tamanho_do_conteudo = 9, alinhamento = "right",
                   negrito = negrito)
  }
}

# A fatura, os totais (dos produtos e da nota; do ICMS e do IPI; do IBS, da CBS e do IS, os itens 4.1 e 4.6 da NT
# 2026.010), o ISSQN e o transportador com os volumes, cada um onde a geometria da folha diz.
desenhar_totais_e_transporte_do_danfe = function(nota, geometria) {
  if (!is.na(geometria$topo_da_fatura)) {
    desenhar_texto("FATURA / DUPLICATAS", 0.25, geometria$topo_da_fatura + 0.04, tamanho = 6, negrito = TRUE)
    desenhar_caixa(0.25, geometria$topo_da_fatura + ESPACO_DO_TITULO_DO_QUADRO, 20.57, ALTURA_DA_LINHA_DE_CAMPOS,
                   conteudo = nota$quadro_da_fatura$linhas, tamanho_do_conteudo = 9)
  }
  topo_dos_totais = geometria$topo_dos_totais
  desenhar_texto("TOTAL DOS PRODUTOS E TOTAL DA NOTA", 0.25, topo_dos_totais + 0.04, tamanho = 6, negrito = TRUE)
  linha_dos_totais = topo_dos_totais + ESPACO_DO_TITULO_DO_QUADRO
  desenhar_linha_de_valores(linha_dos_totais, c("VALOR TOTAL DOS PRODUTOS", "VALOR DO FRETE", "VALOR DO SEGURO", "DESCONTO",
                                                "OUTRAS DESPESAS ACESS\u00d3RIAS"),
                            c(nota$valor_produtos, nota$valor_frete, nota$valor_seguro, nota$valor_desconto, nota$valor_outros))
  # O total da nota é o vNFTot (com o IBS, a CBS e o IS) quando a nota o traz (o item 4.11 da NT 2026.010).
  total_da_nota = nota$valor_nota_com_tributos
  if (is.na(total_da_nota)) {
    total_da_nota = nota$valor_nota
  }
  desenhar_linha_de_valores(linha_dos_totais + ALTURA_DA_LINHA_DE_CAMPOS, "VALOR TOTAL DA NOTA", total_da_nota,
                            negrito = TRUE)

  topo_do_icms = geometria$topo_do_icms
  desenhar_texto("TOTAL DO ICMS / IPI", 0.25, topo_do_icms + 0.04, tamanho = 6, negrito = TRUE)
  linha_do_icms = topo_do_icms + ESPACO_DO_TITULO_DO_QUADRO
  desenhar_linha_de_valores(linha_do_icms, c("BASE DE C\u00c1LCULO DO ICMS", "VALOR DO ICMS", "BASE DE C\u00c1LCULO DO ICMS ST",
                                             "VALOR DO ICMS ST", "VALOR DO IPI"),
                            c(nota$base_icms, nota$valor_icms, nota$base_st, nota$valor_st, nota$valor_ipi))
  if (geometria$tem_fcp) {
    linha_do_icms = linha_do_icms + ALTURA_DA_LINHA_DE_CAMPOS
    desenhar_linha_de_valores(linha_do_icms, c("VALOR DO FCP", "VALOR DO FCP RETIDO POR ST", "VALOR DO DIFAL NA UF DE DESTINO",
                                               "VALOR DO FCP NA UF DE DESTINO"),
                              c(nota$valor_fcp, nota$valor_fcp_st, nota$valor_difal, nota$valor_fcp_uf_destino))
  }
  if (geometria$tem_icms_monofasico) {
    linha_do_icms = linha_do_icms + ALTURA_DA_LINHA_DE_CAMPOS
    # As bases do ICMS monofásico são quantidades (qBCMono e qBCMonoReten), com até 4 casas.
    desenhar_linha_de_valores(linha_do_icms, c("BC DO ICMS MONOF\u00c1SICO", "VALOR DO ICMS MONOF\u00c1SICO",
                                               "BC DO ICMS MONOF\u00c1SICO POR RETEN\u00c7\u00c3O",
                                               "VALOR DO ICMS MONOF\u00c1SICO POR RETEN\u00c7\u00c3O"),
                              c(numero_brasileiro(as.numeric(nota$base_icms_monofasico), 2, 4),
                                numero_brasileiro(as.numeric(nota$valor_icms_monofasico)),
                                numero_brasileiro(as.numeric(nota$base_icms_monofasico_retencao), 2, 4),
                                numero_brasileiro(as.numeric(nota$valor_icms_monofasico_retencao))), ja_formatados = TRUE)
  }

  topo_do_ibs = geometria$topo_do_ibs
  desenhar_texto("TOTAL DO IBS / CBS / IS", 0.25, topo_do_ibs + 0.04, tamanho = 6, negrito = TRUE)
  linha_do_ibs = topo_do_ibs + ESPACO_DO_TITULO_DO_QUADRO
  desenhar_linha_de_valores(linha_do_ibs, c("VALOR DA CBS", "VALOR DO IBS UF", "VALOR DO IBS MUNIC\u00cdPIO",
                                            "VALOR DO IMPOSTO SELETIVO"),
                            c(nota$valor_cbs, nota$valor_ibs_uf, nota$valor_ibs_municipio, nota$valor_is))
  if (nota$tem_grupo_monofasico) {
    desenhar_linha_de_valores(linha_do_ibs + ALTURA_DA_LINHA_DE_CAMPOS,
                              c("VALOR DO IBS MONOF\u00c1SICO", "VALOR DA CBS MONOF\u00c1SICA",
                                "VALOR DO IBS MONOF\u00c1SICO POR RETEN\u00c7\u00c3O",
                                "VALOR DA CBS MONOF\u00c1SICA POR RETEN\u00c7\u00c3O"),
                              c(nota$valor_ibs_monofasico, nota$valor_cbs_monofasica, nota$valor_ibs_monofasico_retencao,
                                nota$valor_cbs_monofasica_retencao))
  }

  if (!is.na(geometria$topo_do_issqn)) {
    inscricao_municipal = nota$emitente_im
    if (is.na(inscricao_municipal)) {
      inscricao_municipal = ""
    }
    desenhar_texto("C\u00c1LCULO DO ISSQN", 0.25, geometria$topo_do_issqn + 0.04, tamanho = 6, negrito = TRUE)
    desenhar_linha_de_valores(geometria$topo_do_issqn + ESPACO_DO_TITULO_DO_QUADRO,
                              c("INSCRI\u00c7\u00c3O MUNICIPAL", "VALOR TOTAL DOS SERVI\u00c7OS", "BASE DE C\u00c1LCULO DO ISSQN",
                                "VALOR DO ISSQN"),
                              c(inscricao_municipal, numero_brasileiro(as.numeric(nota$servicos)),
                                numero_brasileiro(as.numeric(nota$base_iss)), numero_brasileiro(as.numeric(nota$valor_iss))),
                              ja_formatados = TRUE)
  }

  topo_do_transporte = geometria$topo_do_transporte
  desenhar_texto("TRANSPORTADOR / VOLUMES TRANSPORTADOS", 0.25, topo_do_transporte + 0.04, tamanho = 6, negrito = TRUE)
  linha_1 = topo_do_transporte + ESPACO_DO_TITULO_DO_QUADRO
  linha_2 = linha_1 + ALTURA_DA_LINHA_DE_CAMPOS
  linha_3 = linha_2 + ALTURA_DA_LINHA_DE_CAMPOS
  desenhar_caixa(0.25, linha_1, 9.02, 0.85, titulo = "NOME / RAZ\u00c3O SOCIAL", conteudo = nota$transportador_nome,
                 tamanho_do_conteudo = 9)
  desenhar_caixa(9.27, linha_1, 2.79, 0.85, titulo = "FRETE POR CONTA", conteudo = texto_da_modalidade_do_frete(nota$modalidade_frete),
                 tamanho_do_conteudo = 6)
  desenhar_caixa(12.06, linha_1, 1.78, 0.85, titulo = "C\u00d3DIGO ANTT", conteudo = nota$antt, tamanho_do_conteudo = 8)
  desenhar_caixa(13.84, linha_1, 2.29, 0.85, titulo = "PLACA DO VE\u00cdCULO", conteudo = nota$placa, tamanho_do_conteudo = 9)
  desenhar_caixa(16.13, linha_1, 0.76, 0.85, titulo = "UF", conteudo = nota$placa_uf, tamanho_do_conteudo = 9)
  desenhar_caixa(16.89, linha_1, 3.93, 0.85, titulo = "CNPJ / CPF", conteudo = documento_formatado(nota$transportador_documento),
                 tamanho_do_conteudo = 9)
  desenhar_caixa(0.25, linha_2, 9.02, 0.85, titulo = "ENDERE\u00c7O", conteudo = nota$transportador_endereco, tamanho_do_conteudo = 9)
  desenhar_caixa(9.27, linha_2, 6.86, 0.85, titulo = "MUNIC\u00cdPIO", conteudo = nota$transportador_municipio, tamanho_do_conteudo = 9)
  desenhar_caixa(16.13, linha_2, 0.76, 0.85, titulo = "UF", conteudo = nota$transportador_uf, tamanho_do_conteudo = 9)
  desenhar_caixa(16.89, linha_2, 3.93, 0.85, titulo = "INSCRI\u00c7\u00c3O ESTADUAL", conteudo = nota$transportador_ie,
                 tamanho_do_conteudo = 9)
  desenhar_caixa(0.25, linha_3, 2.92, 0.85, titulo = "QUANTIDADE", conteudo = nota$volumes, tamanho_do_conteudo = 9)
  desenhar_caixa(3.17, linha_3, 3.05, 0.85, titulo = "ESP\u00c9CIE", conteudo = nota$especie, tamanho_do_conteudo = 9)
  desenhar_caixa(6.22, linha_3, 3.05, 0.85, titulo = "MARCA", conteudo = nota$marca, tamanho_do_conteudo = 9)
  desenhar_caixa(9.27, linha_3, 4.83, 0.85, titulo = "NUMERA\u00c7\u00c3O", conteudo = nota$numeracao, tamanho_do_conteudo = 9)
  desenhar_caixa(14.10, linha_3, 3.43, 0.85, titulo = "PESO BRUTO", conteudo = numero_brasileiro(as.numeric(nota$peso_bruto), 3),
                 tamanho_do_conteudo = 9, alinhamento = "right")
  desenhar_caixa(17.53, linha_3, 3.29, 0.85, titulo = "PESO L\u00cdQUIDO", conteudo = numero_brasileiro(as.numeric(nota$peso_liquido), 3),
                 tamanho_do_conteudo = 9, alinhamento = "right")
}

# A modalidade do frete (modFrete) por extenso, como os DANFE costumam mostrar.
texto_da_modalidade_do_frete = function(modalidade) {
  textos = c("0" = "0-POR CONTA DO REMET", "1" = "1-POR CONTA DO DEST", "2" = "2-POR CONTA DE TERCEIROS",
             "3" = "3-PR\u00d3PRIO POR CONTA DO REMET", "4" = "4-PR\u00d3PRIO POR CONTA DO DEST", "9" = "9-SEM FRETE")
  if (is.na(modalidade) || !(modalidade %in% names(textos))) {
    return(modalidade)
  }
  textos[[modalidade]]
}

# O quadro dos produtos: os títulos das colunas, as linhas de cada item (cada coluna com a sua linha daquela posição do
# item), o destaque tracejado entre os itens e, quando sobram, as informações complementares.
desenhar_produtos_do_danfe = function(nota, pagina, topo, altura) {
  desenhar_texto("DADOS DOS PRODUTOS / SERVI\u00c7OS", 0.25, topo - 0.38, tamanho = 6, negrito = TRUE)
  desenhar_caixa(0.25, topo, 20.57, altura)
  colunas = COLUNAS_DOS_PRODUTOS_DO_DANFE
  inicios = 0.25 + cumsum(c(0, colunas$largura))[seq_len(nrow(colunas))]
  # Com a continuação das informações complementares embaixo, as colunas param no último item.
  fim_das_colunas = topo + altura
  if (length(pagina$continuacao) > 0) {
    fim_das_colunas = topo + 0.5 + nrow(pagina$linhas) * ALTURA_DA_LINHA_DOS_PRODUTOS + 0.1
  }
  for (posicao in seq_len(nrow(colunas))) {
    desenhar_caixa(inicios[posicao], topo, colunas$largura[posicao], 0.45, conteudo = colunas$titulo[posicao],
                   tamanho_do_conteudo = 5, negrito = TRUE, alinhamento = "centre")
    if (posicao > 1) {
      desenhar_linha(inicios[posicao], topo, inicios[posicao], fim_das_colunas)
    }
  }
  linhas = pagina$linhas
  y = topo + 0.5
  for (posicao in seq_len(nrow(linhas))) {
    linha = linhas[posicao, ]
    # O tracejado fica no meio do espaço entre a última linha do item anterior e a primeira deste.
    if (linha$primeira && posicao > 1) {
      desenhar_linha(0.25, y - 0.08, 20.82, y - 0.08, tracejada = TRUE)
    }
    desenhar_linha_do_item(nota$itens_do_quadro[[linha$item]], linha$linha, linha$texto, inicios, y)
    y = y + ALTURA_DA_LINHA_DOS_PRODUTOS
  }
  if (length(pagina$continuacao) > 0) {
    y = y + 0.1
    desenhar_linha(0.25, y, 20.82, y)
    desenhar_texto("INFORMA\u00c7\u00d5ES COMPLEMENTARES (CONTINUA\u00c7\u00c3O)", 0.35, y + 0.05, tamanho = 6, negrito = TRUE)
    y = y + 0.35
    for (texto in pagina$continuacao) {
      desenhar_texto(texto, 0.35, y, tamanho = TAMANHO_DOS_PRODUTOS)
      y = y + ALTURA_DA_LINHA_DOS_PRODUTOS
    }
  }
}

# Uma linha de um item: em cada coluna, o que fica naquela posição do item (os valores só na primeira; as alíquotas e
# os valores dos tributos, dois por linha, como no modelo da NT 2026.010).
desenhar_linha_do_item = function(item, numero_da_linha, texto_da_descricao, inicios, y) {
  desenhar_texto_na_coluna(texto_da_descricao, inicio_da_coluna_dos_produtos(inicios, "descricao"),
                           largura_da_coluna_dos_produtos("descricao"), y, "left")
  if (numero_da_linha <= nrow(item$cst_cfop)) {
    desenhar_rotulo_e_valor(item$cst_cfop$rotulo[numero_da_linha], item$cst_cfop$valor[numero_da_linha],
                            inicio_da_coluna_dos_produtos(inicios, "cst_cfop"), largura_da_coluna_dos_produtos("cst_cfop"), y)
  }
  if (numero_da_linha <= length(item$quantidade)) {
    desenhar_texto_na_coluna(item$quantidade[numero_da_linha], inicio_da_coluna_dos_produtos(inicios, "quantidade"),
                             largura_da_coluna_dos_produtos("quantidade"), y, "right")
  }
  if (numero_da_linha == 1) {
    desenhar_texto_na_coluna(item$valor_unitario, inicio_da_coluna_dos_produtos(inicios, "valor_unitario"),
                             largura_da_coluna_dos_produtos("valor_unitario"), y, "right")
    desenhar_texto_na_coluna(item$valor_total, inicio_da_coluna_dos_produtos(inicios, "valor_total"),
                             largura_da_coluna_dos_produtos("valor_total"), y, "right")
  }
  if (numero_da_linha <= nrow(item$bases)) {
    desenhar_rotulo_e_valor(item$bases$rotulo[numero_da_linha], item$bases$valor[numero_da_linha],
                            inicio_da_coluna_dos_produtos(inicios, "bases"), largura_da_coluna_dos_produtos("bases"), y)
  }
  tributos_da_linha = item$posicoes_dos_tributos[item$posicoes_dos_tributos$linha == numero_da_linha, ]
  for (numero_na_linha in seq_len(nrow(tributos_da_linha))) {
    desenhar_tributo_do_item(item$tributos[tributos_da_linha$tributo[numero_na_linha], ], inicios,
                             tributos_da_linha$metade[numero_na_linha], y)
  }
}

largura_da_coluna_dos_produtos = function(coluna) {
  COLUNAS_DOS_PRODUTOS_DO_DANFE$largura[COLUNAS_DOS_PRODUTOS_DO_DANFE$coluna == coluna]
}

inicio_da_coluna_dos_produtos = function(inicios, coluna) {
  inicios[COLUNAS_DOS_PRODUTOS_DO_DANFE$coluna == coluna]
}

# Um tributo nas colunas das alíquotas e dos valores: na metade da esquerda (0), na da direita (1) ou nas colunas
# inteiras (NA).
desenhar_tributo_do_item = function(tributo, inicios, metade, y) {
  if (is.na(metade)) {
    largura_da_aliquota = largura_da_coluna_dos_produtos("aliquotas")
    largura_do_valor = largura_da_coluna_dos_produtos("tributos")
    inicio_da_aliquota = inicio_da_coluna_dos_produtos(inicios, "aliquotas")
    inicio_do_valor = inicio_da_coluna_dos_produtos(inicios, "tributos")
  } else {
    largura_da_aliquota = largura_da_coluna_dos_produtos("aliquotas") / 2
    largura_do_valor = largura_da_coluna_dos_produtos("tributos") / 2
    inicio_da_aliquota = inicio_da_coluna_dos_produtos(inicios, "aliquotas") + metade * largura_da_aliquota
    inicio_do_valor = inicio_da_coluna_dos_produtos(inicios, "tributos") + metade * largura_do_valor
  }
  desenhar_rotulo_e_valor(tributo$rotulo, tributo$aliquota, inicio_da_aliquota, largura_da_aliquota, y)
  desenhar_rotulo_e_valor(tributo$rotulo, tributo$valor, inicio_do_valor, largura_do_valor, y)
}

desenhar_texto_na_coluna = function(texto, inicio, largura, y, alinhamento) {
  if (is.na(texto) || texto == "") {
    return(invisible(NULL))
  }
  x = switch(alinhamento, left = inicio + 0.05, right = inicio + largura - 0.05, centre = inicio + largura / 2)
  desenhar_texto(texto, x, y, tamanho = TAMANHO_DOS_PRODUTOS, alinhamento = alinhamento)
}

# O rótulo à esquerda e o valor à direita, no espaço dado; quando os dois não cabem juntos no tamanho dos produtos,
# saem um ponto menores e, se nem assim (um valor de muitos dígitos), no tamanho que cabe, para um não cobrir o outro.
desenhar_rotulo_e_valor = function(rotulo, valor, inicio, largura, y) {
  if (is.na(valor) || valor == "") {
    return(invisible(NULL))
  }
  tamanho = TAMANHO_DOS_PRODUTOS
  if (largura_do_rotulo_e_do_valor(rotulo, valor, tamanho) > largura) {
    tamanho = TAMANHO_DOS_PRODUTOS - 1
  }
  largura_no_tamanho_menor = largura_do_rotulo_e_do_valor(rotulo, valor, tamanho)
  if (largura_no_tamanho_menor > largura) {
    tamanho = tamanho * largura / largura_no_tamanho_menor
  }
  desenhar_texto(rotulo, inicio + 0.05, y, tamanho = tamanho)
  desenhar_texto(valor, inicio + largura - 0.05, y, tamanho = tamanho, alinhamento = "right")
}

# A largura do rótulo e do valor lado a lado, com as margens e o espaço entre os dois.
largura_do_rotulo_e_do_valor = function(rotulo, valor, tamanho) {
  largura_do_texto(rotulo, tamanho) + largura_do_texto(valor, tamanho) + 0.15
}

# Os dados adicionais, no pé da primeira folha: as informações complementares, o espaço reservado ao fisco e, quando a
# nota traz o QR Code (o infNFeSupl), o quadro dele (o item 4.7 da NT 2026.010).
desenhar_dados_adicionais_do_danfe = function(nota, pagina) {
  desenhar_texto("DADOS ADICIONAIS", 0.25, TOPO_DOS_DADOS_ADICIONAIS - 0.38, tamanho = 6, negrito = TRUE)
  largura_das_informacoes = largura_das_informacoes_complementares(nota)
  desenhar_caixa(0.25, TOPO_DOS_DADOS_ADICIONAIS, largura_das_informacoes, ALTURA_DOS_DADOS_ADICIONAIS,
                 titulo = "INFORMA\u00c7\u00d5ES COMPLEMENTARES", conteudo = pagina$informacoes,
                 tamanho_do_conteudo = TAMANHO_DOS_PRODUTOS)
  inicio_do_fisco = 0.25 + largura_das_informacoes
  if (is.na(nota$qrcode)) {
    desenhar_caixa(inicio_do_fisco, TOPO_DOS_DADOS_ADICIONAIS, 20.82 - inicio_do_fisco, ALTURA_DOS_DADOS_ADICIONAIS,
                   titulo = "RESERVADO AO FISCO")
    return(invisible(NULL))
  }
  largura_do_quadro_do_qrcode = 4.00
  inicio_do_qrcode = 20.82 - largura_do_quadro_do_qrcode
  desenhar_caixa(inicio_do_fisco, TOPO_DOS_DADOS_ADICIONAIS, inicio_do_qrcode - inicio_do_fisco, ALTURA_DOS_DADOS_ADICIONAIS,
                 titulo = "RESERVADO AO FISCO")
  desenhar_caixa(inicio_do_qrcode, TOPO_DOS_DADOS_ADICIONAIS, largura_do_quadro_do_qrcode, ALTURA_DOS_DADOS_ADICIONAIS,
                 titulo = "QR CODE")
  lado_do_qrcode = 2.4
  desenhar_qrcode(nota$qrcode, inicio_do_qrcode + (largura_do_quadro_do_qrcode - lado_do_qrcode) / 2,
                  TOPO_DOS_DADOS_ADICIONAIS + 0.4, lado_do_qrcode)
}
