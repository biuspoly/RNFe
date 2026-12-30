# O DANFSe em PDF (A4, retrato, uma página), pela Nota Técnica SE/CGNFS-e 008/2026, versão 1.03.01: o Padrão (o
# DANFSe v2.1, Anexo I) e o Especial (o DANFSe Especial v1.0, Anexo II, dos novos fatos geradores do IBS e da CBS). O
# Padrão tem o cabeçalho, os dados da NFS-e com o QR-Code da consulta pública, o prestador, o tomador, o destinatário,
# o intermediário, o serviço, a tributação municipal, a federal, a do IBS e da CBS e a do Simples Nacional, os totais,
# as informações complementares e o canhoto; o Especial troca o serviço e o ISSQN pela operação, os imóveis, os bens
# móveis e os condomínios. O bloco que a nota não tem vira uma linha com a frase da NT, e o espaço que sobra vai para
# as informações complementares. O Padrão da versão 1.02 (o v2.0) foi conferido em 18/11/2026 com o gerador oficial da
# Receita (calculadora-rtc-gerador-danfse, no GitHub), e, onde ele diverge da NT, vale a NT; o que a versão 1.03 mudou
# e o Especial seguem só a NT.

#' @include pdf_comum.R danfe.R nfse_ler.R
NULL

ENDERECO_DA_CONSULTA_DA_NFSE = "https://www.nfse.gov.br/ConsultaPublica/?tpc=1&chave="
COLUNAS_DO_DANFSE = c(0.30, 5.41, 10.51, 15.62)
LARGURA_DA_COLUNA_DO_DANFSE = 5.09
CINZA_DO_DANFSE = grDevices::gray(0.95)
# O texto de cada código que o DANFSe mostra, pela documentação do schema da NFS-e Nacional (o tribISSQN pelo
# Anexo I do leiaute, que corrige a ordem do schema 1.00).
TEXTOS_DOS_CODIGOS_DO_DANFSE = list(
  ambiente_gerador = c("1" = "Prefeitura", "2" = "Sistema Nacional da NFS-e"),
  ambiente = c("1" = "Produ\u00e7\u00e3o", "2" = "Homologa\u00e7\u00e3o"),
  tipo_emitente = c("1" = "Prestador", "2" = "Tomador", "3" = "Intermedi\u00e1rio"),
  situacao = c("100" = "NFS-e gerada", "101" = "NFS-e de substitui\u00e7\u00e3o gerada",
               "102" = "NFS-e de decis\u00e3o judicial", "103" = "NFS-e avulsa", "107" = "NFS-e MEI"),
  finalidade = c("0" = "NFS-e regular"),
  prestador_simples_nacional = c("1" = "N\u00e3o optante", "2" = "Optante, Microempreendedor Individual (MEI)",
                                 "3" = "Optante, Microempresa ou Empresa de Pequeno Porte (ME/EPP)"),
  prestador_regime_apuracao_simples = c("1" = "Tributos federais e municipal apurados pelo Simples Nacional",
                                        "2" = "Tributos federais apurados pelo Simples Nacional e ISSQN por fora dele, conforme a legisla\u00e7\u00e3o municipal",
                                        "3" = "Tributos federais e municipal apurados por fora do Simples Nacional, conforme a legisla\u00e7\u00e3o federal e a municipal de cada tributo"),
  prestador_regime_especial = c("0" = "Nenhum", "1" = "Ato cooperado (cooperativa)", "2" = "Estimativa",
                                "3" = "Microempresa municipal", "4" = "Not\u00e1rio ou registrador",
                                "5" = "Profissional aut\u00f4nomo", "6" = "Sociedade de profissionais",
                                "9" = "Outros"),
  tributacao_issqn = c("1" = "Opera\u00e7\u00e3o tribut\u00e1vel", "2" = "Imunidade",
                       "3" = "Exporta\u00e7\u00e3o de servi\u00e7o", "4" = "N\u00e3o incid\u00eancia"),
  retencao_issqn = c("1" = "N\u00e3o retido", "2" = "Retido pelo tomador",
                     "3" = "Retido pelo intermedi\u00e1rio"),
  retencao_pis_cofins = c("0" = "PIS, COFINS e CSLL n\u00e3o retidos", "1" = "PIS e COFINS retidos",
                          "2" = "PIS e COFINS n\u00e3o retidos", "3" = "PIS, COFINS e CSLL retidos",
                          "4" = "PIS e COFINS retidos, CSLL n\u00e3o retida",
                          "5" = "PIS retido, COFINS e CSLL n\u00e3o retidos",
                          "6" = "COFINS retida, PIS e CSLL n\u00e3o retidos",
                          "7" = "PIS n\u00e3o retido, COFINS e CSLL retidos",
                          "8" = "PIS e COFINS n\u00e3o retidos, CSLL retida",
                          "9" = "COFINS n\u00e3o retida, PIS e CSLL retidos")
)
# A nota 7 do item 2.4.5 (e a 8 do 3.4.1) da NT SE/CGNFS-e 008/2026: o PIS e a COFINS de apuração própria só até a
# competência de 2026.
DANFSE_SEM_PIS_E_COFINS_PROPRIOS_DESDE = as.Date("2027-01-01")

texto_do_codigo_do_danfse = function(nota, coluna) {
  unname(TEXTOS_DOS_CODIGOS_DO_DANFSE[[coluna]][as.character(nota[[coluna]])])
}

# A marca d'água da NFS-e cancelada ou substituída (itens 2.5.1 e 2.5.2): na diagonal, com 50 pontos no mínimo, em cinza
# K35. Vai por cima do resto, com metade da opacidade de um cinza mais escuro, que no papel branco dá o K35.
MARCAS_DO_DANFSE = c(normal = NA, cancelada = "CANCELADA", substituida = "SUBSTITU\u00cdDA")
COR_DA_MARCA_DO_DANFSE = grDevices::rgb(0.3, 0.3, 0.3, alpha = 0.5)
TIPOS_DE_IMUNIDADE_DO_ISSQN = c(
  "0" = "Imunidade (tipo n\u00e3o informado na nota de origem)",
  "1" = "Patrim\u00f4nio, renda ou servi\u00e7os, uns dos outros",
  "2" = "Templos de qualquer culto",
  "3" = "Patrim\u00f4nio, renda ou servi\u00e7os dos partidos pol\u00edticos, entidades sindicais e institui\u00e7\u00f5es sem fins lucrativos",
  "4" = "Livros, jornais, peri\u00f3dicos e o papel destinado a sua impress\u00e3o",
  "5" = "Fonogramas e videofonogramas musicais produzidos no Brasil"
)
SUSPENSOES_DO_ISSQN = c("1" = "Exigibilidade Suspensa por Decis\u00e3o Judicial",
                        "2" = "Exigibilidade Suspensa por Processo Administrativo")
# As descrições do tipo de benefício municipal (o TBMISSQN do leiaute), sem os nomes dos campos que o leiaute cita.
BENEFICIOS_MUNICIPAIS = c("1" = "Isen\u00e7\u00e3o", "2" = "Redu\u00e7\u00e3o da BC em %",
                          "3" = "Redu\u00e7\u00e3o da BC em R$", "4" = "Al\u00edquota Diferenciada")
# Os tipos de cobrança e de desconto do condomínio, pela documentação do schema 1.02 (TSRTCTpCobranca e
# TSRTCTpDesconto).
TIPOS_DE_COBRANCA_DO_CONDOMINIO = c("01" = "Condom\u00ednio Ordin\u00e1rio", "02" = "Condom\u00ednio Privativo",
                                    "03" = "Fundo De Promo\u00e7\u00e3o E Propaganda (FPP)", "04" = "Impostos e Taxas",
                                    "05" = "Fundo de Reserva", "99" = "Outra Cobran\u00e7a")
TIPOS_DE_DESCONTO_DO_CONDOMINIO = c("1" = "Desconto Incondicionado", "2" = "Desconto Condicionado")
MODELOS_DO_DANFSE = c("automatico", "padrao", "especial")
# Os novos fatos geradores do IBS e da CBS, que levam o DANFSe Especial (o item 3 da NT 008): os subitens 99.02 a 99.05
# do código de tributação nacional, como a regra 372 do Anexo I do leiaute 1.02 os lista.
SUBITENS_DOS_NOVOS_FATOS_GERADORES = c("9902", "9903", "9904", "9905")
# Quantos registros cada campo de várias linhas do Especial mostra (as notas 5 e 6 do item 3.4.1); o que passa vira
# "(...)" na linha seguinte.
REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS = 5
REGISTROS_DOS_BENS_MOVEIS = 10
ALTURA_DA_LINHA_DE_REGISTRO = 0.29

#' DANFSe em PDF
#'
#' Desenha o DANFSe (o documento auxiliar da NFS-e Nacional) em A4, numa página,
#' pela Nota Técnica SE/CGNFS-e 008/2026, versão 1.03.01: o DANFSe v2.1 (o
#' Padrão, do Anexo I) ou o DANFSe Especial v1.0 (o do Anexo II, para os novos
#' fatos geradores do IBS e da CBS).
#'
#' O Padrão traz o cabeçalho (com "NFS-e SEM VALIDADE JURÍDICA" na Produção
#' Restrita), os dados da NFS-e, o QR-Code da consulta pública, o prestador (com
#' a situação no Simples Nacional e os regimes de apuração), o tomador, o
#' destinatário e o intermediário (ou a frase de que a nota não os identifica),
#' o serviço, a tributação municipal, a federal (o PIS e a COFINS próprios até a
#' competência de 2026), a do IBS e da CBS e a do Simples Nacional (só do
#' prestador optante), os totais, as informações complementares (com os totais
#' aproximados dos tributos) e o canhoto, com a logomarca oficial da NFS-e no
#' cabeçalho. O Especial troca o serviço e a tributação municipal pela
#' operação, pelos imóveis (o município, a copropriedade e os valores da
#' locação, os CIB ou os endereços e as inscrições imobiliárias), pelos bens
#' móveis e pelos condomínios (as cobranças e os descontos), não mostra a
#' inscrição municipal de ninguém e diz no cabeçalho "Operação Não Sujeita ao
#' ISSQN".
#'
#' O campo sem informação leva um traço; o texto que passa do tamanho que a NT
#' sugere leva reticências; nas informações complementares, a do contribuinte é
#' a que se abrevia primeiro. As datas e as horas saem como estão no XML. Na
#' NFS-e com o PIS e a COFINS retidos (`tpRetPisCofins` 1), as contribuições
#' sociais retidas somam a CSLL, o PIS e a COFINS, e o PIS e a COFINS de apuração
#' própria saem zerados. Os ajustes da base do IBS e da CBS saem sem o sinal. Os
#' campos do Simples Nacional que a NT 008 v1.03 acrescentou (o regime de
#' apuração do IBS e da CBS, a atividade, a receita bruta e as alíquotas e os
#' valores do IBS e da CBS no Simples) ainda não estão no leiaute 1.02 da NFS-e:
#' o DANFSe os lê de onde a NT diz e mostra o código como vem, porque a tabela
#' das descrições ainda não saiu; até lá, saem com o traço.
#'
#' A página é uma só (o item 2.2 da NT). Quando a nota traz mais do que cabe (o
#' Especial cresce um registro por linha), saem, nesta ordem, a linha do
#' endereço e do e-mail das pessoas, do intermediário ao prestador (a nota 1 do
#' Anexo deixa suprimir), o canhoto (opcional, item 2.1.14) e linhas da
#' descrição; se nem assim couber, a função para com erro.
#'
#' A NFS-e cancelada ou substituída leva a marca d'água "CANCELADA" ou
#' "SUBSTITUÍDA": o XML da nota não diz isso (o cancelamento é um evento), e a
#' situação vai em `situacao` (os eventos da nota vêm em [nfse_situacao()]).
#'
#' Precisa do pacote `qrcode`.
#'
#' @param xml A NFS-e Nacional: o caminho do arquivo ou o texto do XML.
#' @param arquivo O PDF a gravar.
#' @param situacao `"normal"`, `"cancelada"` ou `"substituida"` (a marca d'água
#'   dos itens 2.5.1 e 2.5.2 da NT).
#' @param modelo `"automatico"` (o Especial para os códigos de tributação
#'   nacional 99.02 a 99.05, os novos fatos geradores, e o Padrão para os
#'   demais), `"padrao"` ou `"especial"`.
#' @return O caminho do PDF, invisível.
#' @seealso [nfse_ler()], [nfse_emitir()], [nfse_situacao()]
#' @source Nota Técnica SE/CGNFS-e 008/2026, versão 1.03.01 (15/12/2026), itens
#'   2.1 a 2.5 e o Anexo I (o Padrão), 3.1 a 3.5 e o Anexo II (o Especial), e a
#'   logomarca da NFS-e no endereço que ela dá; os subitens dos novos fatos
#'   geradores, pela regra 372 do Anexo I do leiaute 1.02 (10/12/2026); na nota
#'   do leiaute novo, a Nota Técnica SE/CGNFS-e 009, versão 1.02 (item 2.11, o
#'   destinatário) e o schema 1.02 (os tipos de cobrança e de desconto do
#'   condomínio).
#' @examples
#' \donttest{
#' if (requireNamespace("qrcode", quietly = TRUE)) {
#'   nfse = system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe")
#'   danfse_pdf(nfse, file.path(tempdir(), "danfse.pdf"))
#' }
#' }
#' @export
danfse_pdf = function(xml, arquivo, situacao = "normal", modelo = "automatico") {
  if (length(situacao) != 1 || !(situacao %in% names(MARCAS_DO_DANFSE))) {
    stop("Informe a situa\u00e7\u00e3o: ", paste0("\"", names(MARCAS_DO_DANFSE), "\"", collapse = ", "), ".", call. = FALSE)
  }
  if (length(modelo) != 1 || !(modelo %in% MODELOS_DO_DANFSE)) {
    stop("Informe o modelo: ", paste0("\"", MODELOS_DO_DANFSE, "\"", collapse = ", "), ".", call. = FALSE)
  }
  exigir_pacotes("qrcode")
  lida = nfse_ler(xml)
  if (nrow(lida$nfses) == 0) {
    stop("O XML n\u00e3o traz uma NFS-e Nacional: ", lida$arquivos$problema[1], call. = FALSE)
  }
  nota = lida$nfses[1, ]
  documento = ler_o_xml_para_assinar(xml)
  informacao = xml2::xml_find_first(documento, "//*[local-name()='infNFSe']")
  dps = xml2::xml_find_first(informacao, ".//*[local-name()='infDPS']")
  especial = identical(modelo, "especial") ||
    (identical(modelo, "automatico") && substr(nota$codigo_tributacao_nacional, 1, 4) %in% SUBITENS_DOS_NOVOS_FATOS_GERADORES)
  encaixe = encaixe_do_danfse(nota, dps, informacao, especial)
  abrir_o_pdf(arquivo, LARGURA_DO_A4, ALTURA_DO_A4, familia = "Helvetica")
  on.exit(grDevices::dev.off(), add = TRUE)
  grid::grid.newpage()
  # A borda da página, de 1 ponto, com o lado de fora a 0,15 cm da beirada (itens 2.2.2 e 2.2.3: a margem tem no mínimo
  # 0,15 cm, e o traço é desenhado centrado no caminho); os blocos começam a 0,30 cm (o Anexo I).
  distancia_do_caminho = 0.15 + METADE_DO_PONTO_EM_CM
  grid::grid.rect(x = grid::unit(distancia_do_caminho, "cm"), y = grid::unit(ALTURA_DO_A4 - distancia_do_caminho, "cm"),
                  width = grid::unit(LARGURA_DO_A4 - 2 * distancia_do_caminho, "cm"),
                  height = grid::unit(ALTURA_DO_A4 - 2 * distancia_do_caminho, "cm"), just = c("left", "top"),
                  gp = grid::gpar(fill = NA, lwd = ESPESSURA_DE_UM_PONTO))
  y = desenhar_os_blocos_do_danfse(nota, dps, informacao, especial, encaixe)
  desenhar_informacoes_do_danfse(nota, dps, y, especial, encaixe$canhoto)
  if (encaixe$canhoto) {
    desenhar_canhoto_do_danfse(nota)
  }
  if (!is.na(MARCAS_DO_DANFSE[[situacao]])) {
    grid::grid.text(texto_para_o_pdf(MARCAS_DO_DANFSE[[situacao]]), x = grid::unit(0.5, "npc"), y = grid::unit(0.5, "npc"),
                    rot = 55, gp = grid::gpar(fontsize = 80, col = COR_DA_MARCA_DO_DANFSE))
  }
  invisible(arquivo)
}

# O DANFSe tem uma página só (o item 2.2 da NT). Quando o que a nota traz não cabe (o Especial com imóveis, bens ou
# condomínios cresce um registro por linha), sai primeiro a linha do endereço e do e-mail das pessoas, que a nota 1 do
# Anexo deixa suprimir, do intermediário ao prestador; depois o canhoto, que é opcional (o item 2.1.14); por fim, as
# linhas da descrição, com reticências. Cabe quando as informações complementares, menos o xInfComp, que a NT manda
# abreviar, aparecem inteiras, com a linha dos totais dos tributos. As medidas saem de um PDF que não é gravado.
encaixe_do_danfse = function(nota, dps, informacao, especial) {
  grDevices::pdf(NULL, width = LARGURA_DO_A4 / 2.54, height = ALTURA_DO_A4 / 2.54, family = "Helvetica",
                 encoding = "WinAnsi.enc")
  on.exit(grDevices::dev.off(), add = TRUE)
  encaixe = list(enderecos = c(prest = TRUE, toma = TRUE, dest = TRUE, interm = TRUE), canhoto = TRUE,
                 linhas_da_descricao = LINHAS_DA_DESCRICAO_DO_SERVICO)
  if (cabe_na_pagina_do_danfse(nota, dps, informacao, especial, encaixe)) {
    return(encaixe)
  }
  for (pessoa in c("interm", "dest", "toma", "prest")) {
    encaixe$enderecos[[pessoa]] = FALSE
    if (cabe_na_pagina_do_danfse(nota, dps, informacao, especial, encaixe)) {
      return(encaixe)
    }
  }
  encaixe$canhoto = FALSE
  if (cabe_na_pagina_do_danfse(nota, dps, informacao, especial, encaixe)) {
    return(encaixe)
  }
  for (linhas_da_descricao in rev(seq_len(LINHAS_DA_DESCRICAO_DO_SERVICO - 1))) {
    encaixe$linhas_da_descricao = linhas_da_descricao
    if (cabe_na_pagina_do_danfse(nota, dps, informacao, especial, encaixe)) {
      return(encaixe)
    }
  }
  stop("A NFS-e traz mais do que cabe na p\u00e1gina \u00fanica do DANFSe (o item 2.2 da NT 008), mesmo sem as linhas de ",
       "endere\u00e7o, sem o canhoto e com uma linha s\u00f3 da descri\u00e7\u00e3o.", call. = FALSE)
}

cabe_na_pagina_do_danfse = function(nota, dps, informacao, especial, encaixe) {
  grid::grid.newpage()
  inicio_das_informacoes = desenhar_os_blocos_do_danfse(nota, dps, informacao, especial, encaixe)
  informacoes = informacoes_complementares_do_danfse(nota, dps, especial)
  linhas_necessarias = length(quebrar_texto(paste(informacoes$demais, collapse = " | "), 20.2, 7))
  if (!is.na(informacoes$contribuinte)) {
    linhas_necessarias = linhas_necessarias + 1
  }
  linhas_das_informacoes_na_pagina(inicio_das_informacoes, encaixe$canhoto) >= linhas_necessarias
}

# Quantas linhas de 7 pontos cabem nas informações complementares, deixando a linha dos totais dos tributos: até o
# canhoto ou, sem ele, até a borda da página. Negativo quando nem a linha dos totais cabe.
linhas_das_informacoes_na_pagina = function(inicio_das_informacoes, com_canhoto) {
  if (com_canhoto) {
    fim_das_informacoes = 28.10
  } else {
    fim_das_informacoes = ALTURA_DO_A4 - 0.25
  }
  floor((fim_das_informacoes - 0.1 - (inicio_das_informacoes + 0.45) - 0.35) / 0.29)
}

# Os blocos do DANFSe, do cabeçalho aos totais; devolve onde começam as informações complementares.
desenhar_os_blocos_do_danfse = function(nota, dps, informacao, especial, encaixe) {
  desenhar_cabecalho_do_danfse(nota, especial)
  y = desenhar_dados_da_nfse(nota, informacao, dps)
  tomador = pessoa_do_danfse(dps, "toma")
  # O leiaute 1.02 (item 2.11 da NT SE/CGNFS-e 009) põe o dest e o indDest no infDPS; o XSD de 20/10/2026 da Produção
  # Restrita os deixava no IBSCBS.
  destinatario = pessoa_do_danfse(dps, "dest")
  if (is.null(destinatario)) {
    destinatario = pessoa_do_danfse(dps, "IBSCBS/dest")
  }
  # No Especial, o prestador é o fornecedor e o tomador é o adquirente, e ninguém tem a inscrição municipal (item 3.1).
  if (especial) {
    titulo_do_prestador = "FORNECEDOR"
    titulo_do_tomador = "ADQUIRENTE"
  } else {
    titulo_do_prestador = "PRESTADOR / FORNECEDOR"
    titulo_do_tomador = "TOMADOR / ADQUIRENTE"
  }
  y = desenhar_pessoa_do_danfse(titulo_do_prestador, pessoa_do_danfse(dps, "prest", nota, informacao), y,
                                paste(titulo_do_prestador, "N\u00c3O IDENTIFICADO NA NFS-e"), com_inscricao = !especial,
                                com_simples = TRUE, nota = nota,
                                regime_ibs_cbs = texto_pelo_caminho(dps, "prest/regTrib/regApIBSCBSSN"),
                                com_endereco = encaixe$enderecos[["prest"]])
  y = desenhar_pessoa_do_danfse(titulo_do_tomador, tomador, y,
                                "TOMADOR/ADQUIRENTE DA OPERA\u00c7\u00c3O N\u00c3O IDENTIFICADO NA NFS-e", com_inscricao = !especial,
                                com_endereco = encaixe$enderecos[["toma"]])
  # A nota 3: o indDest 0 diz que o destinatário é o próprio tomador (o leiaute não repete os dados dele).
  if (identical(texto_pelo_caminho(dps, "indDest|IBSCBS/indDest"), "0")) {
    y = desenhar_linha_unica_do_danfse("O DESTINAT\u00c1RIO \u00c9 O PR\u00d3PRIO TOMADOR/ADQUIRENTE DA OPERA\u00c7\u00c3O", y)
  } else {
    y = desenhar_pessoa_do_danfse("DESTINAT\u00c1RIO DA OPERA\u00c7\u00c3O", destinatario, y,
                                  "DESTINAT\u00c1RIO DA OPERA\u00c7\u00c3O N\u00c3O IDENTIFICADO NA NFS-e", com_inscricao = FALSE,
                                  com_endereco = encaixe$enderecos[["dest"]])
  }
  y = desenhar_pessoa_do_danfse("INTERMEDI\u00c1RIO DA OPERA\u00c7\u00c3O", pessoa_do_danfse(dps, "interm"), y,
                                "INTERMEDI\u00c1RIO DA OPERA\u00c7\u00c3O N\u00c3O IDENTIFICADO NA NFS-e", com_inscricao = !especial,
                                com_endereco = encaixe$enderecos[["interm"]])
  if (especial) {
    # O Especial não tem o bloco do ISSQN nem a frase de que a operação não é sujeita a ele: o cabeçalho já diz.
    y = desenhar_operacao_do_danfse(nota, dps, y, encaixe$linhas_da_descricao)
    y = desenhar_imoveis_do_danfse(dps, y)
    y = desenhar_bens_moveis_do_danfse(dps, y)
    y = desenhar_condominios_do_danfse(dps, y)
  } else {
    y = desenhar_servico_do_danfse(nota, dps, y, encaixe$linhas_da_descricao)
    y = desenhar_tributacao_municipal_do_danfse(nota, dps, informacao, y)
  }
  y = desenhar_tributacao_federal_do_danfse(nota, y)
  y = desenhar_ibs_cbs_do_danfse(nota, dps, informacao, y, especial)
  y = desenhar_simples_nacional_do_danfse(nota, informacao, y)
  desenhar_totais_do_danfse(nota, y, especial)
}

# O conteúdo do campo: o texto, ou um traço quando a nota não tem (a nota 12 da NT). No campo em que o item 2.4.5 diz
# "caso a descrição supere 37 caracteres", o texto maior fica com os 37 e as reticências (`supere`); no que só traz o
# tamanho do campo, o texto inteiro, com as reticências, cabe nele (`tamanho`).
conteudo_do_danfse = function(texto, supere = NA, tamanho = NA) {
  if (length(texto) == 0 || is.na(texto) || texto == "") {
    return("-")
  }
  texto = as.character(texto)
  if (!is.na(supere) && nchar(texto) > supere) {
    texto = paste0(substr(texto, 1, supere), "...")
  }
  if (!is.na(tamanho) && nchar(texto) > tamanho) {
    texto = paste0(substr(texto, 1, tamanho - 3), "...")
  }
  texto
}

# O texto numa linha da largura (em centímetros): o que não cabe sai, com reticências no lugar (item 2.1).
texto_na_largura = function(texto, largura, tamanho) {
  while (nchar(texto) > 4 && largura_do_texto(texto, tamanho) > largura) {
    texto = paste0(substr(texto, 1, nchar(texto) - 4), "...")
  }
  texto
}

# A data e a hora de um instante do XML (dd/mm/aaaa hh:mm:ss), como estão nele, no fuso dele (item 2.1: o campo
# representa o conteúdo da tag).
data_e_hora_do_danfse = function(texto) {
  if (is.na(texto)) {
    return(NA_character_)
  }
  paste(data_do_xml(texto), hora_do_xml(texto))
}

reais_do_danfse = function(valor) {
  if (is.na(valor)) "-" else paste("R$", numero_brasileiro(as.numeric(valor)))
}

percentual_do_danfse = function(valor) {
  if (is.na(valor)) "-" else paste0(numero_brasileiro(as.numeric(valor)), "%")
}

# Um campo do DANFSe: o título (6 pontos, em negrito) e o conteúdo (7 pontos) embaixo, numa linha só.
campo_do_danfse = function(esquerda, superior, largura, altura, titulo, conteudo, sombreado = FALSE, tamanho_do_titulo = 6) {
  if (sombreado) {
    grid::grid.rect(x = grid::unit(esquerda, "cm"), y = grid::unit(ALTURA_DO_A4 - superior, "cm"), width = grid::unit(largura, "cm"),
                    height = grid::unit(altura, "cm"), just = c("left", "top"), gp = grid::gpar(fill = CINZA_DO_DANFSE, col = NA))
  }
  desenhar_texto(titulo, esquerda + 0.1, superior + 0.06, tamanho = tamanho_do_titulo, negrito = TRUE)
  if (!is.null(conteudo)) {
    desenhar_texto(texto_na_largura(conteudo, largura - 0.15, 7), esquerda + 0.1, superior + 0.33, tamanho = 7)
  }
}

# O título de um bloco (7 pontos, caixa alta, sombreado) na primeira coluna da primeira linha, e a linha de cima.
titulo_do_bloco_do_danfse = function(titulo, superior, altura = 0.63) {
  desenhar_linha(0.30, superior, 20.70, superior, espessura = ESPESSURA_DE_MEIO_PONTO)
  grid::grid.rect(x = grid::unit(0.30, "cm"), y = grid::unit(ALTURA_DO_A4 - superior, "cm"), width = grid::unit(5.09, "cm"),
                  height = grid::unit(altura, "cm"), just = c("left", "top"), gp = grid::gpar(fill = CINZA_DO_DANFSE, col = NA))
  desenhar_texto(titulo, 0.40, superior + 0.12, tamanho = 7, negrito = TRUE)
}

# O bloco que a nota não tem: uma linha de 0,32 cm com a frase da NT (as notas 2, 3 e 4).
desenhar_linha_unica_do_danfse = function(frase, y) {
  desenhar_linha(0.30, y, 20.70, y, espessura = ESPESSURA_DE_MEIO_PONTO)
  grid::grid.rect(x = grid::unit(0.30, "cm"), y = grid::unit(ALTURA_DO_A4 - y, "cm"), width = grid::unit(20.40, "cm"),
                  height = grid::unit(0.32, "cm"), just = c("left", "top"), gp = grid::gpar(fill = CINZA_DO_DANFSE, col = NA))
  desenhar_texto(frase, 0.40, y + 0.06, tamanho = 7, negrito = TRUE)
  y + 0.32
}

# O cabeçalho (o item 2.4.3 e, no Especial, o 3.4): a logomarca, o nome do modelo e, à direita, o município e os
# ambientes ou, no Especial, "Operação Não Sujeita ao ISSQN" e o tipo de ambiente.
desenhar_cabecalho_do_danfse = function(nota, especial) {
  grid::grid.rect(x = grid::unit(0.30, "cm"), y = grid::unit(ALTURA_DO_A4 - 0.30, "cm"), width = grid::unit(20.40, "cm"),
                  height = grid::unit(1.16, "cm"), just = c("left", "top"),
                  gp = grid::gpar(fill = CINZA_DO_DANFSE, lwd = ESPESSURA_DE_MEIO_PONTO))
  # A logomarca da NFS-e a 0,49 cm da esquerda e 0,44 cm do alto, sem deformar. O 4,00 cm por 0,85 cm do Anexo I é o
  # tamanho mínimo (a coluna "Tamanhos Mínimos" do item 2.4.5): a altura é a menor que deixa os dois lados nele ou acima.
  logomarca = readRDS(system.file("extdata", "logo_nfse.rds", package = "RNFe"))
  altura_da_logomarca = max(0.85, 4.00 * nrow(logomarca) / ncol(logomarca))
  grid::grid.raster(logomarca, x = grid::unit(0.49, "cm"), y = grid::unit(ALTURA_DO_A4 - 0.44, "cm"),
                    width = grid::unit(altura_da_logomarca * ncol(logomarca) / nrow(logomarca), "cm"),
                    height = grid::unit(altura_da_logomarca, "cm"), just = c("left", "top"))
  if (especial) {
    nome_do_modelo = "DANFSe Especial v1.0"
  } else {
    nome_do_modelo = "DANFSe v2.1"
  }
  desenhar_texto(nome_do_modelo, 10.50, 0.40, tamanho = 9, negrito = TRUE, alinhamento = "centre")
  desenhar_texto("Documento Auxiliar da NFS-e", 10.50, 0.75, tamanho = 9, negrito = TRUE, alinhamento = "centre")
  if (identical(as.character(nota$ambiente), "2")) {
    grid::grid.text(texto_para_o_pdf("NFS-e SEM VALIDADE JUR\u00cdDICA"), x = grid::unit(10.50, "cm"), y = grid::unit(ALTURA_DO_A4 - 1.10, "cm"),
                    just = c("centre", "top"), gp = grid::gpar(fontsize = 9, fontface = "bold", col = "red"))
  }
  if (especial) {
    desenhar_texto("Opera\u00e7\u00e3o N\u00e3o Sujeita ao ISSQN", 15.72, 0.40, tamanho = 8)
    desenhar_texto(paste("Tipo de Ambiente:", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "ambiente"))), 15.72, 0.97, tamanho = 6)
    return(invisible(NULL))
  }
  if (!identical(substr(nota$codigo_tributacao_nacional, 1, 2), "99")) {
    desenhar_texto(paste0("Munic\u00edpio: ", conteudo_do_danfse(nota$local_emissao_municipio), " / ",
                          conteudo_do_danfse(nota$emitente_uf)), 15.72, 0.40, tamanho = 8)
  }
  desenhar_texto(paste("Ambiente Gerador:", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "ambiente_gerador"))), 15.72, 0.97, tamanho = 6)
  desenhar_texto(paste("Tipo de Ambiente:", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "ambiente"))), 15.72, 1.22, tamanho = 6)
}

desenhar_dados_da_nfse = function(nota, informacao, dps) {
  campo_do_danfse(0.30, 1.48, 15.30, 0.77, "CHAVE DE ACESSO DA NFS-E", nota$chave, tamanho_do_titulo = 7)
  campo_do_danfse(0.30, 2.27, 5.09, 0.67, "N\u00daMERO DA NFS-E", conteudo_do_danfse(nota$numero), tamanho_do_titulo = 7)
  campo_do_danfse(5.41, 2.27, 5.09, 0.67, "COMPET\u00caNCIA DA NFS-E", conteudo_do_danfse(format(nota$competencia, "%d/%m/%Y")),
                  tamanho_do_titulo = 7)
  campo_do_danfse(10.51, 2.27, 5.09, 0.67, "DATA E HORA DA EMISS\u00c3O DA NFS-E",
                  conteudo_do_danfse(data_e_hora_do_danfse(texto_pelo_caminho(informacao, "dhProc"))), tamanho_do_titulo = 7)
  campo_do_danfse(0.30, 2.96, 5.09, 0.67, "N\u00daMERO DA DPS", conteudo_do_danfse(nota$numero_dps), tamanho_do_titulo = 7)
  campo_do_danfse(5.41, 2.96, 5.09, 0.67, "S\u00c9RIE DA DPS", conteudo_do_danfse(nota$serie_dps), tamanho_do_titulo = 7)
  campo_do_danfse(10.51, 2.96, 5.09, 0.67, "DATA E HORA DA EMISS\u00c3O DA DPS",
                  conteudo_do_danfse(data_e_hora_do_danfse(texto_pelo_caminho(dps, "dhEmi"))), tamanho_do_titulo = 7)
  campo_do_danfse(0.30, 3.65, 5.09, 0.67, "EMITENTE DA NFS-E", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "tipo_emitente")), sombreado = TRUE,
                  tamanho_do_titulo = 7)
  campo_do_danfse(5.41, 3.65, 5.09, 0.67, "SITUA\u00c7\u00c3O DA NFS-E", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "situacao"), 37), tamanho_do_titulo = 7)
  campo_do_danfse(10.51, 3.65, 5.09, 0.67, "FINALIDADE", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "finalidade"), 37), tamanho_do_titulo = 7)
  desenhar_qrcode(paste0(ENDERECO_DA_CONSULTA_DA_NFSE, nota$chave), 17.48, 1.67, 1.52)
  complemento = c("A autenticidade desta NFS-e pode ser verificada", "pela leitura deste c\u00f3digo QR ou pela consulta da",
                  "chave de acesso no portal nacional da NFS-e")
  for (posicao in seq_along(complemento)) {
    desenhar_texto(complemento[posicao], 15.80, 3.36 + (posicao - 1) * 0.22, tamanho = 6)
  }
  4.34
}

# Uma pessoa da DPS (prest, toma, interm ou IBSCBS/dest): o documento, a inscrição municipal, o telefone, o nome, o
# município e a UF, o código IBGE e o CEP, o endereço e o e-mail. NULL quando a nota não a traz. Do prestador que é o
# emitente sem os dados repetidos na DPS, vêm os do emitente.
pessoa_do_danfse = function(dps, grupo, nota = NULL, informacao = NULL) {
  no = xml2::xml_find_first(dps, paste0("./", paste0("*[local-name()='", strsplit(grupo, "/")[[1]], "']", collapse = "/")))
  if (inherits(no, "xml_missing")) {
    return(NULL)
  }
  if (grupo == "prest" && is.na(texto_pelo_caminho(no, "xNome")) && !is.null(informacao)) {
    emitente = xml2::xml_find_first(informacao, "*[local-name()='emit']")
    if (identical(texto_pelo_caminho(emitente, "CNPJ|CPF"), texto_pelo_caminho(no, "CNPJ|CPF"))) {
      no = emitente
    }
  }
  codigo = texto_pelo_caminho(no, "end/endNac/cMun|enderNac/cMun")
  nome_do_municipio = if (is.na(codigo)) texto_pelo_caminho(no, "end/endExt/xCidade") else municipio_com_a_uf(codigo)
  cep = texto_pelo_caminho(no, "end/endNac/CEP|enderNac/CEP")
  codigo_postal_do_exterior = texto_pelo_caminho(no, "end/endExt/cEndPost")
  partes_do_endereco = c(texto_pelo_caminho(no, "end/xLgr|enderNac/xLgr"), texto_pelo_caminho(no, "end/nro|enderNac/nro"),
                         texto_pelo_caminho(no, "end/xCpl|enderNac/xCpl"), texto_pelo_caminho(no, "end/xBairro|enderNac/xBairro"))
  list(documento = texto_pelo_caminho(no, "CNPJ|CPF|NIF"), inscricao = texto_pelo_caminho(no, "IM"),
       telefone = texto_pelo_caminho(no, "fone"), nome = texto_pelo_caminho(no, "xNome"), municipio = nome_do_municipio,
       codigo_e_cep = if (is.na(codigo)) codigo_postal_do_exterior else paste(codigo, "/", cep_do_danfse(cep)),
       endereco = if (all(is.na(partes_do_endereco))) NA_character_ else paste(partes_do_endereco[!is.na(partes_do_endereco)], collapse = ", "),
       email = texto_pelo_caminho(no, "email"))
}

# O CEP na máscara da NT 008 (nn.nnn-nnn).
cep_do_danfse = function(cep) {
  if (is.na(cep)) NA_character_ else sub("^([0-9]{2})([0-9]{3})([0-9]{3})$", "\\1.\\2-\\3", cep)
}

# O município pelo código do IBGE, com a UF ("Fortaleza / CE"); NA quando o código não está na tabela.
municipio_com_a_uf = function(codigo) {
  if (is.na(codigo)) {
    return(NA_character_)
  }
  municipios = tabela_interna("municipios")
  posicao = match(codigo, municipios$codigo)
  if (is.na(posicao)) NA_character_ else paste(municipios$nome[posicao], "/", municipios$uf[posicao])
}

# A pessoa: o documento, a inscrição municipal (fora do Especial), o telefone, o nome e o município; a linha do endereço
# e do e-mail, que a nota 1 do Anexo deixa suprimir (`com_endereco`); no prestador, a linha do Simples Nacional.
desenhar_pessoa_do_danfse = function(titulo, pessoa, y, frase_sem_pessoa, com_inscricao = TRUE, com_simples = FALSE, nota = NULL,
                                     regime_ibs_cbs = NA_character_, com_endereco = TRUE) {
  if (is.null(pessoa)) {
    return(desenhar_linha_unica_do_danfse(frase_sem_pessoa, y))
  }
  titulo_do_bloco_do_danfse(titulo, y)
  campo_do_danfse(5.41, y, 5.09, 0.63, "CNPJ / CPF / NIF", conteudo_do_danfse(documento_formatado(pessoa$documento)))
  if (com_inscricao) {
    campo_do_danfse(10.51, y, 5.09, 0.63, "Indicador Municipal (Inscri\u00e7\u00e3o)", conteudo_do_danfse(pessoa$inscricao))
  }
  campo_do_danfse(15.62, y, 5.09, 0.63, "Telefone", conteudo_do_danfse(pessoa$telefone))
  campo_do_danfse(0.30, y + 0.64, 10.19, 0.63, "Nome / Nome Empresarial", conteudo_do_danfse(pessoa$nome, 77))
  campo_do_danfse(10.51, y + 0.64, 5.09, 0.63, "Munic\u00edpio / Sigla UF", conteudo_do_danfse(pessoa$municipio, tamanho = 37))
  campo_do_danfse(15.62, y + 0.64, 5.09, 0.63, "C\u00f3digo IBGE / CEP", conteudo_do_danfse(pessoa$codigo_e_cep))
  y_da_linha_do_simples = y + 1.30
  if (com_endereco) {
    campo_do_danfse(0.30, y + 1.30, 10.19, 0.63, "Endere\u00e7o", conteudo_do_danfse(pessoa$endereco, 77))
    campo_do_danfse(10.51, y + 1.30, 10.19, 0.63, "E-mail", conteudo_do_danfse(pessoa$email, 77))
    y_da_linha_do_simples = y + 1.94
  }
  if (com_simples) {
    # As três posições do Anexo I da versão 1.03: o Simples na primeira coluna, o regime de apuração na segunda (com duas
    # de largura; a tabela do item 2.4.5 diz 10,51, mas o modelo, que a NT manda seguir, o põe na segunda) e o regime do
    # IBS e da CBS na quarta. Este ainda não está no leiaute 1.02, nem a tabela das descrições: sai o código.
    campo_do_danfse(0.30, y_da_linha_do_simples, 5.09, 0.63, "Simples Nacional na Data de Compet\u00eancia",
                    conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "prestador_simples_nacional"), 37))
    campo_do_danfse(5.41, y_da_linha_do_simples, 10.19, 0.63, "Regime de Apura\u00e7\u00e3o Tribut\u00e1ria pelo SN",
                    conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "prestador_regime_apuracao_simples"), 77))
    campo_do_danfse(15.62, y_da_linha_do_simples, 5.09, 0.63, "Reg. Apur. Tribut\u00e1ria pelo SN para IBS/CBS",
                    conteudo_do_danfse(regime_ibs_cbs, 37))
    return(y_da_linha_do_simples + 0.64)
  }
  y_da_linha_do_simples
}

desenhar_servico_do_danfse = function(nota, dps, y, linhas_da_descricao) {
  titulo_do_bloco_do_danfse("SERVI\u00c7O PRESTADO", y)
  codigos_de_tributacao = c(codigo_nacional_com_pontos(nota), nota$codigo_tributacao_municipal)
  codigos_de_tributacao = codigos_de_tributacao[!is.na(codigos_de_tributacao)]
  campo_do_danfse(5.41, y, 5.09, 0.63, "C\u00f3digo de Tributa\u00e7\u00e3o Nacional / Municipal",
                  conteudo_do_danfse(paste(codigos_de_tributacao, collapse = " / ")))
  campo_do_danfse(10.51, y, 5.09, 0.63, "C\u00f3digo da NBS", conteudo_do_danfse(nbs_com_pontos(nota)))
  campo_do_danfse(15.62, y, 5.09, 0.63, "Local da Presta\u00e7\u00e3o / Sigla UF / Pa\u00eds",
                  conteudo_do_danfse(local_da_prestacao_do_danfse(nota), tamanho = 42))
  # A descrição da tributação nacional ou municipal: 7 pontos (o mínimo do item 2.4.4), até 167 caracteres e na largura
  # do quadro, com reticências no que não cabe.
  descricao_do_codigo = nota$tributacao_municipal
  if (is.na(descricao_do_codigo)) {
    descricao_do_codigo = nota$tributacao_nacional
  }
  desenhar_texto(texto_na_largura(conteudo_do_danfse(descricao_do_codigo, 167), 20.2, 7), 0.40, y + 0.70, tamanho = 7)
  y = desenhar_atividade_do_simples_do_danfse(dps, y + 1.05)
  desenhar_descricao_do_danfse("Descri\u00e7\u00e3o do Servi\u00e7o", nota$descricao_servico, y, linhas_da_descricao)
}

# A atividade do Simples Nacional (o cAtvSN da NT 008 v1.03, que o leiaute 1.02 ainda não tem): a linha só aparece
# quando a nota traz o código (a nota 6 do item 2.4.5), e sai o código, porque a tabela das descrições ainda não saiu.
desenhar_atividade_do_simples_do_danfse = function(dps, y) {
  atividade_do_simples = texto_pelo_caminho(dps, "serv/cServ/cAtvSN")
  if (is.na(atividade_do_simples)) {
    return(y)
  }
  campo_do_danfse(0.30, y - 0.06, 20.40, 0.63, "C\u00f3digo da Atividade do Simples Nacional",
                  conteudo_do_danfse(atividade_do_simples, 167))
  y + 0.66
}

# A descrição do serviço ou da operação: o título e as linhas de 7 pontos (até 12, ou menos quando a página não tem
# espaço), com reticências no que não cabe.
desenhar_descricao_do_danfse = function(titulo, descricao, y, linhas_da_descricao) {
  linhas_desenhadas = linhas_com_reticencias(quebrar_texto(conteudo_do_danfse(descricao, 1297), 20.2, 7),
                                             linhas_da_descricao, 20.2)
  desenhar_texto(titulo, 0.40, y, tamanho = 6, negrito = TRUE)
  for (numero_da_linha in seq_along(linhas_desenhadas)) {
    desenhar_texto(linhas_desenhadas[numero_da_linha], 0.40, y + 0.25 + (numero_da_linha - 1) * 0.29, tamanho = 7)
  }
  y + 0.30 + max(1, length(linhas_desenhadas)) * 0.29 + 0.1
}

# O bloco da operação do DANFSe Especial (o item 3.1.1): o código de tributação nacional (sem o municipal), a NBS, o
# local, as descrições do código e da NBS lado a lado (77 caracteres cada), a atividade do Simples e a descrição.
desenhar_operacao_do_danfse = function(nota, dps, y, linhas_da_descricao) {
  titulo_do_bloco_do_danfse("OPERA\u00c7\u00c3O / FORNECIMENTO", y)
  campo_do_danfse(5.41, y, 5.09, 0.63, "C\u00f3digo de Tributa\u00e7\u00e3o Nacional", conteudo_do_danfse(codigo_nacional_com_pontos(nota)))
  campo_do_danfse(10.51, y, 5.09, 0.63, "C\u00f3digo da NBS", conteudo_do_danfse(nbs_com_pontos(nota)))
  campo_do_danfse(15.62, y, 5.09, 0.63, "Local da Opera\u00e7\u00e3o / Sigla UF / Pa\u00eds",
                  conteudo_do_danfse(local_da_prestacao_do_danfse(nota), tamanho = 42))
  desenhar_texto(texto_na_largura(conteudo_do_danfse(nota$tributacao_nacional, 77), 10.0, 7), 0.40, y + 0.70, tamanho = 7)
  desenhar_texto(texto_na_largura(conteudo_do_danfse(nota$nbs_descricao, 77), 10.0, 7), 10.61, y + 0.70, tamanho = 7)
  y = desenhar_atividade_do_simples_do_danfse(dps, y + 1.05)
  desenhar_descricao_do_danfse("Descri\u00e7\u00e3o da Opera\u00e7\u00e3o", nota$descricao_servico, y, linhas_da_descricao)
}

# O código de tributação nacional na máscara da NT (nn.nn.nn).
codigo_nacional_com_pontos = function(nota) {
  if (is.na(nota$codigo_tributacao_nacional)) {
    return(NA_character_)
  }
  sub("^([0-9]{2})([0-9]{2})([0-9]{2})$", "\\1.\\2.\\3", nota$codigo_tributacao_nacional)
}

# O código da NBS na máscara da NT (n.nnnn.nn.nn).
nbs_com_pontos = function(nota) {
  if (is.na(nota$nbs)) {
    return(NA_character_)
  }
  sub("^([0-9])([0-9]{4})([0-9]{2})([0-9]{2})$", "\\1.\\2.\\3.\\4", nota$nbs)
}

# O município e a UF (pelo código do IBGE) e, na prestação no exterior, o país (o código ISO de 2 letras).
local_da_prestacao_do_danfse = function(nota) {
  local_da_prestacao = municipio_com_a_uf(nota$prestacao_codigo_municipio)
  if (is.na(local_da_prestacao)) {
    local_da_prestacao = nota$prestacao_local
  }
  if (!is.na(nota$prestacao_pais)) {
    municipio_e_pais = c(local_da_prestacao, nota$prestacao_pais)
    local_da_prestacao = paste(municipio_e_pais[!is.na(municipio_e_pais)], collapse = " / ")
  }
  local_da_prestacao
}

# Até o máximo de registros de um campo de várias linhas do Especial (as notas 5 e 6 do item 3.4.1), um por linha, e
# "(...)" na linha seguinte quando a nota tem mais.
registros_ate_o_maximo = function(registros_da_nota, maximo_de_registros) {
  if (length(registros_da_nota) <= maximo_de_registros) {
    return(registros_da_nota)
  }
  c(registros_da_nota[seq_len(maximo_de_registros)], "(...)")
}

# Um campo de várias linhas: o título e um registro por linha, cada um na largura do campo, com reticências.
campo_de_varias_linhas_do_danfse = function(esquerda, superior, largura, titulo, registros_do_campo) {
  desenhar_texto(titulo, esquerda + 0.1, superior + 0.06, tamanho = 6, negrito = TRUE)
  if (length(registros_do_campo) == 0) {
    registros_do_campo = "-"
  }
  for (numero_da_linha in seq_along(registros_do_campo)) {
    desenhar_texto(texto_na_largura(registros_do_campo[numero_da_linha], largura - 0.15, 7), esquerda + 0.1,
                   superior + 0.33 + (numero_da_linha - 1) * ALTURA_DA_LINHA_DE_REGISTRO, tamanho = 7)
  }
}

# A altura de uma linha de campos de várias linhas: a de uma linha comum, mais uma linha de 7 pontos por registro além
# do primeiro, pelo campo com mais registros.
altura_da_linha_de_varias_linhas = function(registros_do_campo_mais_longo) {
  0.64 + (max(1, registros_do_campo_mais_longo) - 1) * ALTURA_DA_LINHA_DE_REGISTRO
}

# Os imóveis objeto da operação (o item 3.1.2): o município, a data de vencimento original e, na locação (o gLocacao,
# que só os subitens 99.03 têm), a copropriedade e os valores; depois, os CIB ou os endereços e as inscrições
# imobiliárias das unidades. Sem o grupo, o bloco não aparece (a nota 7).
desenhar_imoveis_do_danfse = function(dps, y) {
  imovel = xml2::xml_find_first(dps, caminho_pelo_nome_local("IBSCBS/imovel"))
  if (inherits(imovel, "xml_missing")) {
    return(y)
  }
  titulo_do_bloco_do_danfse("IM\u00d3VEIS OBJETO DA OPERA\u00c7\u00c3O", y)
  codigo_do_municipio = texto_pelo_caminho(imovel, "cMun")
  codigo_e_municipio = c(codigo_do_municipio, municipio_com_a_uf(codigo_do_municipio))
  codigo_e_municipio = codigo_e_municipio[!is.na(codigo_e_municipio)]
  campo_do_danfse(5.41, y, 10.19, 0.63, "C\u00f3digo IBGE / Munic\u00edpio / Sigla UF",
                  conteudo_do_danfse(paste(codigo_e_municipio, collapse = " / "), tamanho = 46))
  campo_do_danfse(15.62, y, 5.09, 0.63, "Data de Vencimento Original",
                  conteudo_do_danfse(data_do_xml(texto_pelo_caminho(imovel, "gLocacao/dVencOrig"))))
  y = y + 0.64
  locacao = xml2::xml_find_first(imovel, caminho_pelo_nome_local("gLocacao"))
  if (!inherits(locacao, "xml_missing")) {
    campo_do_danfse(0.30, y, 5.09, 0.63, "Percentual de Copropriedade",
                    percentual_do_danfse(texto_pelo_caminho(locacao, "pCopropriedade")))
    campo_do_danfse(5.41, y, 5.09, 0.63, "Valor Total da Opera\u00e7\u00e3o com Bem Im\u00f3vel",
                    reais_do_danfse(texto_pelo_caminho(locacao, "vTotOper")))
    campo_do_danfse(10.51, y, 5.09, 0.63, "Valor Total do Desconto Incondicionado",
                    reais_do_danfse(texto_pelo_caminho(locacao, "vDescIncondTot")))
    campo_do_danfse(15.62, y, 5.09, 0.63, "Valor Total do Desconto Condicionado",
                    reais_do_danfse(texto_pelo_caminho(locacao, "vDescCondTot")))
    y = y + 0.64
  }
  # Cada unidade numa linha, com o CIB ou o endereço e a inscrição dela lado a lado (o traço na que não tem inscrição).
  # No leiaute 1.01 o imóvel é uma unidade só, com o CIB ou o endereço e a inscrição nele mesmo.
  unidades_do_imovel = xml2::xml_find_all(imovel, caminho_pelo_nome_local("gUnidImob"))
  if (length(unidades_do_imovel) == 0 && !is.na(texto_pelo_caminho(imovel, "cCIB|end/xLgr"))) {
    unidades_do_imovel = list(imovel)
  }
  enderecos_das_unidades = character()
  inscricoes_das_unidades = character()
  for (unidade in unidades_do_imovel) {
    enderecos_das_unidades = c(enderecos_das_unidades, cib_ou_endereco_do_danfse(unidade))
    inscricoes_das_unidades = c(inscricoes_das_unidades, conteudo_do_danfse(texto_pelo_caminho(unidade, "inscImobFisc")))
  }
  if (all(inscricoes_das_unidades == "-")) {
    inscricoes_das_unidades = character()
  }
  enderecos_das_unidades = registros_ate_o_maximo(enderecos_das_unidades, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
  inscricoes_das_unidades = registros_ate_o_maximo(inscricoes_das_unidades, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
  campo_de_varias_linhas_do_danfse(0.30, y, 15.28, "CIB(s) / Endere\u00e7o(s)", enderecos_das_unidades)
  campo_de_varias_linhas_do_danfse(15.62, y, 5.09, "Inscri\u00e7\u00e3o(\u00f5es) Imobili\u00e1ria(s)", inscricoes_das_unidades)
  y + altura_da_linha_de_varias_linhas(max(length(enderecos_das_unidades), length(inscricoes_das_unidades)))
}

# O CIB da unidade ou o endereço dela, com os campos juntos e o CEP no fim ("ccc, ccc, ccc, ccc, CEP nn.nnn-nnn"), com
# reticências depois de 77 caracteres.
cib_ou_endereco_do_danfse = function(unidade) {
  cib = texto_pelo_caminho(unidade, "cCIB")
  if (!is.na(cib)) {
    return(cib)
  }
  campos_do_endereco = c(texto_pelo_caminho(unidade, "end/xLgr"), texto_pelo_caminho(unidade, "end/nro"),
                         texto_pelo_caminho(unidade, "end/xCpl"), texto_pelo_caminho(unidade, "end/xBairro"))
  cep = texto_pelo_caminho(unidade, "end/CEP")
  if (!is.na(cep)) {
    campos_do_endereco = c(campos_do_endereco, paste("CEP", cep_do_danfse(cep)))
  }
  campos_do_endereco = campos_do_endereco[!is.na(campos_do_endereco)]
  conteudo_do_danfse(paste(campos_do_endereco, collapse = ", "), 77)
}

# Os bens móveis objeto da operação (o item 3.1.3, até 10): o NCM, a descrição e a quantidade, um bem por linha.
desenhar_bens_moveis_do_danfse = function(dps, y) {
  bens_moveis = xml2::xml_find_all(dps, caminho_pelo_nome_local("IBSCBS/bensMoveis"))
  if (length(bens_moveis) == 0) {
    return(y)
  }
  titulo_do_bloco_do_danfse("BENS M\u00d3VEIS OBJETO DA OPERA\u00c7\u00c3O", y, 0.32)
  y = y + 0.32
  ncm_dos_bens = character()
  descricao_dos_bens = character()
  quantidade_dos_bens = character()
  for (bem_movel in bens_moveis) {
    ncm_do_bem = texto_pelo_caminho(bem_movel, "cNCMBemMovel")
    ncm_dos_bens = c(ncm_dos_bens, sub("^([0-9]{4})([0-9]{2})([0-9]{2})$", "\\1.\\2.\\3", ncm_do_bem))
    descricao_dos_bens = c(descricao_dos_bens, conteudo_do_danfse(texto_pelo_caminho(bem_movel, "xNCMBemMovel"), 77))
    quantidade_dos_bens = c(quantidade_dos_bens, conteudo_do_danfse(texto_pelo_caminho(bem_movel, "qtdNCMBemMovel")))
  }
  ncm_dos_bens = registros_ate_o_maximo(ncm_dos_bens, REGISTROS_DOS_BENS_MOVEIS)
  descricao_dos_bens = registros_ate_o_maximo(descricao_dos_bens, REGISTROS_DOS_BENS_MOVEIS)
  quantidade_dos_bens = registros_ate_o_maximo(quantidade_dos_bens, REGISTROS_DOS_BENS_MOVEIS)
  desenhar_linha(0.30, y, 20.70, y, espessura = ESPESSURA_DE_MEIO_PONTO)
  campo_de_varias_linhas_do_danfse(0.30, y, 5.09, "C\u00f3digo NCM do(s) Bem(ns) M\u00f3vel(is)", ncm_dos_bens)
  campo_de_varias_linhas_do_danfse(5.41, y, 10.19, "Descri\u00e7\u00e3o do(s) Bem(ns) M\u00f3vel(is)", descricao_dos_bens)
  campo_de_varias_linhas_do_danfse(15.62, y, 5.09, "Quantidade do(s) Bem(ns) M\u00f3vel(is)", quantidade_dos_bens)
  y + altura_da_linha_de_varias_linhas(length(ncm_dos_bens))
}

# As operações de condomínios (o item 3.1.4): a data de vencimento original; as cobranças e os descontos (até 5 de
# cada), com o tipo pela descrição do schema, a descrição que a nota traz e o valor.
desenhar_condominios_do_danfse = function(dps, y) {
  condominio = xml2::xml_find_first(dps, caminho_pelo_nome_local("IBSCBS/condominios"))
  if (inherits(condominio, "xml_missing")) {
    return(y)
  }
  titulo_do_bloco_do_danfse("OPERA\u00c7\u00d5ES DE CONDOM\u00cdNIOS", y)
  campo_do_danfse(15.62, y, 5.09, 0.63, "Data de Vencimento Original",
                  conteudo_do_danfse(data_do_xml(texto_pelo_caminho(condominio, "dVencOrig"))))
  y = y + 0.64

  cobrancas = xml2::xml_find_all(condominio, caminho_pelo_nome_local("gCobranca"))
  tipo_das_cobrancas = character()
  descricao_das_cobrancas = character()
  valor_das_cobrancas = character()
  for (cobranca in cobrancas) {
    codigo_da_cobranca = texto_pelo_caminho(cobranca, "tpCobranca")
    tipo_das_cobrancas = c(tipo_das_cobrancas, descricao_do_tipo_do_condominio(codigo_da_cobranca, TIPOS_DE_COBRANCA_DO_CONDOMINIO))
    descricao_das_cobrancas = c(descricao_das_cobrancas, conteudo_do_danfse(texto_pelo_caminho(cobranca, "xTpCobranca"), 77))
    valor_das_cobrancas = c(valor_das_cobrancas, reais_do_danfse(texto_pelo_caminho(cobranca, "vCobranca")))
  }
  if (length(cobrancas) > 0) {
    tipo_das_cobrancas = registros_ate_o_maximo(tipo_das_cobrancas, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
    descricao_das_cobrancas = registros_ate_o_maximo(descricao_das_cobrancas, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
    valor_das_cobrancas = registros_ate_o_maximo(valor_das_cobrancas, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
    desenhar_linha(0.30, y, 20.70, y, espessura = ESPESSURA_DE_MEIO_PONTO)
    campo_de_varias_linhas_do_danfse(0.30, y, 5.09, "Tipo(s) de Cobran\u00e7a", tipo_das_cobrancas)
    campo_de_varias_linhas_do_danfse(5.41, y, 10.19, "Descri\u00e7\u00e3o do(s) Tipo(s) de Cobran\u00e7a", descricao_das_cobrancas)
    campo_de_varias_linhas_do_danfse(15.62, y, 5.09, "Valor da(s) Cobran\u00e7a(s)", valor_das_cobrancas)
    y = y + altura_da_linha_de_varias_linhas(length(tipo_das_cobrancas))
  }

  descontos = xml2::xml_find_all(condominio, caminho_pelo_nome_local("gDesconto"))
  tipo_dos_descontos = character()
  descricao_dos_descontos = character()
  valor_dos_descontos = character()
  for (desconto in descontos) {
    codigo_do_desconto = texto_pelo_caminho(desconto, "tpDesconto")
    tipo_dos_descontos = c(tipo_dos_descontos, descricao_do_tipo_do_condominio(codigo_do_desconto, TIPOS_DE_DESCONTO_DO_CONDOMINIO))
    descricao_dos_descontos = c(descricao_dos_descontos, conteudo_do_danfse(texto_pelo_caminho(desconto, "xTpDesconto"), 77))
    valor_dos_descontos = c(valor_dos_descontos, reais_do_danfse(texto_pelo_caminho(desconto, "vDesconto")))
  }
  if (length(descontos) > 0) {
    tipo_dos_descontos = registros_ate_o_maximo(tipo_dos_descontos, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
    descricao_dos_descontos = registros_ate_o_maximo(descricao_dos_descontos, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
    valor_dos_descontos = registros_ate_o_maximo(valor_dos_descontos, REGISTROS_DOS_IMOVEIS_E_CONDOMINIOS)
    desenhar_linha(0.30, y, 20.70, y, espessura = ESPESSURA_DE_MEIO_PONTO)
    campo_de_varias_linhas_do_danfse(0.30, y, 5.09, "Tipo(s) de Desconto", tipo_dos_descontos)
    campo_de_varias_linhas_do_danfse(5.41, y, 10.19, "Descri\u00e7\u00e3o do(s) Tipo(s) de Desconto", descricao_dos_descontos)
    campo_de_varias_linhas_do_danfse(15.62, y, 5.09, "Valor do(s) Desconto(s)", valor_dos_descontos)
    y = y + altura_da_linha_de_varias_linhas(length(tipo_dos_descontos))
  }
  y
}

# O tipo de cobrança ou de desconto do condomínio pela descrição do schema; o código, se não estiver na lista.
descricao_do_tipo_do_condominio = function(codigo_do_tipo, descricoes_dos_tipos) {
  if (is.na(codigo_do_tipo)) {
    return("-")
  }
  if (codigo_do_tipo %in% names(descricoes_dos_tipos)) {
    return(descricoes_dos_tipos[[codigo_do_tipo]])
  }
  codigo_do_tipo
}

LINHAS_DA_DESCRICAO_DO_SERVICO = 12

# As primeiras `maximo` linhas do texto; quando sobra texto, a última termina em reticências (item 2.1), na largura.
linhas_com_reticencias = function(linhas, maximo, largura) {
  if (length(linhas) <= maximo) {
    return(linhas)
  }
  if (maximo <= 0) {
    return(character())
  }
  linhas = linhas[seq_len(maximo)]
  linhas[maximo] = texto_na_largura(paste0(linhas[maximo], "..."), largura, 7)
  if (!endsWith(linhas[maximo], "...")) {
    linhas[maximo] = paste0(linhas[maximo], "...")
  }
  linhas
}

desenhar_tributacao_municipal_do_danfse = function(nota, dps, informacao, y) {
  # A nota 4: a operação sem incidência do ISSQN (sem o grupo, ou tribISSQN 4, de não incidência) vira uma linha.
  if (is.na(nota$tributacao_issqn) || nota$tributacao_issqn == 4) {
    return(desenhar_linha_unica_do_danfse("TRIBUTA\u00c7\u00c3O MUNICIPAL (ISSQN) - OPERA\u00c7\u00c3O N\u00c3O SUJEITA AO ISSQN", y))
  }
  titulo_do_bloco_do_danfse("TRIBUTA\u00c7\u00c3O MUNICIPAL (ISSQN)", y)
  campo_do_danfse(5.41, y, 5.09, 0.63, "Tipo de Tributa\u00e7\u00e3o do ISSQN", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "tributacao_issqn")))
  incidencia = municipio_com_a_uf(nota$incidencia_codigo_municipio)
  if (is.na(incidencia)) {
    incidencia = nota$incidencia_municipio
  }
  pais_do_resultado = texto_pelo_caminho(dps, "valores/trib/tribMun/cPaisResult")
  if (!is.na(pais_do_resultado)) {
    incidencia = paste(c(incidencia[!is.na(incidencia)], pais_do_resultado), collapse = " / ")
  }
  campo_do_danfse(10.51, y, 10.19, 0.63, "Munic\u00edpio / Sigla UF / Pa\u00eds de Incid\u00eancia do ISSQN", conteudo_do_danfse(incidencia, tamanho = 42))
  y = y + 0.64
  imunidade = texto_pelo_caminho(dps, "valores/trib/tribMun/tpImunidade")
  suspensao = texto_pelo_caminho(dps, "valores/trib/tribMun/exigSusp/tpSusp")
  processo = texto_pelo_caminho(dps, "valores/trib/tribMun/exigSusp/nProcesso")
  if (!all(is.na(c(texto_do_codigo_do_danfse(nota, "prestador_regime_especial"), imunidade, suspensao, processo)))) {
    campo_do_danfse(0.30, y, 5.09, 0.63, "Regime Especial de Tributa\u00e7\u00e3o do ISSQN",
                    conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "prestador_regime_especial"), tamanho = 27))
    campo_do_danfse(5.41, y, 5.09, 0.63, "Tipo de Imunidade do ISSQN",
                    conteudo_do_danfse(if (is.na(imunidade)) NA else TIPOS_DE_IMUNIDADE_DO_ISSQN[[imunidade]], 37))
    campo_do_danfse(10.51, y, 5.09, 0.63, "Suspens\u00e3o da Exigibilidade do ISSQN",
                    conteudo_do_danfse(if (is.na(suspensao)) NA else SUSPENSOES_DO_ISSQN[[suspensao]], 37))
    campo_do_danfse(15.62, y, 5.09, 0.63, "N\u00famero Processo Suspens\u00e3o", conteudo_do_danfse(processo))
    y = y + 0.64
  }
  beneficio = texto_pelo_caminho(informacao, "valores/tpBM")
  calculo_do_beneficio = c(nota$beneficio_municipal_calculado,
                           as.numeric(texto_pelo_caminho(dps, "valores/trib/tribMun/BM/vRedBCBM")))
  calculo_do_beneficio = calculo_do_beneficio[!is.na(calculo_do_beneficio)][1]
  # O total de ajustes do ISSQN: o vAjusteBCISSQN e o vCalcAjusteBCISSQN somados (a fórmula da versão 1.03.01 da NT 008,
  # que é a da NT SE/CGNFS-e 009); na nota do leiaute de antes dela, o vDR ou o vCalcDR.
  ajustes_da_nt_009 = as.numeric(c(texto_pelo_caminho(dps, "valores/vAjusteBC/vAjusteBCISSQN"),
                                   texto_pelo_caminho(informacao, "valores/vCalcAjusteBCISSQN")))
  if (any(!is.na(ajustes_da_nt_009))) {
    deducao_do_issqn = sum(ajustes_da_nt_009, na.rm = TRUE)
  } else {
    deducoes_de_antes = c(as.numeric(texto_pelo_caminho(dps, "valores/vDedRed/vDR")), nota$deducao_calculada)
    deducao_do_issqn = deducoes_de_antes[!is.na(deducoes_de_antes)][1]
  }
  reembolso = as.numeric(texto_pelo_caminho(informacao, "IBSCBS/valores/vCalcReeRepRes"))
  deducoes = c(deducao_do_issqn, reembolso)
  total_das_deducoes = if (all(is.na(deducoes))) NA else sum(deducoes, na.rm = TRUE)
  if (!all(is.na(c(beneficio, calculo_do_beneficio, total_das_deducoes, nota$desconto_incondicionado)))) {
    campo_do_danfse(0.30, y, 5.09, 0.63, "Benef\u00edcio Municipal", conteudo_do_danfse(if (is.na(beneficio)) NA else BENEFICIOS_MUNICIPAIS[[beneficio]]))
    campo_do_danfse(5.41, y, 5.09, 0.63, "C\u00e1lculo do BM", reais_do_danfse(calculo_do_beneficio))
    campo_do_danfse(10.51, y, 5.09, 0.63, "Total de Ajustes (Dedu\u00e7\u00f5es/Redu\u00e7\u00f5es)", reais_do_danfse(total_das_deducoes))
    campo_do_danfse(15.62, y, 5.09, 0.63, "Desconto Incondicionado", reais_do_danfse(nota$desconto_incondicionado))
    y = y + 0.64
  }
  campo_do_danfse(0.30, y, 5.09, 0.63, "BC ISSQN", reais_do_danfse(nota$base_issqn))
  campo_do_danfse(5.41, y, 5.09, 0.63, "Al\u00edquota Aplicada", percentual_do_danfse(nota$aliquota_issqn))
  campo_do_danfse(10.51, y, 5.09, 0.63, "Reten\u00e7\u00e3o do ISSQN", conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "retencao_issqn")))
  campo_do_danfse(15.62, y, 5.09, 0.63, "ISSQN Apurado", reais_do_danfse(nota$valor_issqn))
  y + 0.64
}

desenhar_tributacao_federal_do_danfse = function(nota, y) {
  titulo_do_bloco_do_danfse("TRIBUTA\u00c7\u00c3O FEDERAL (EXCETO CBS)", y)
  campo_do_danfse(5.41, y, 5.09, 0.63, "IRRF", reais_do_danfse(nota$valor_retido_irrf))
  campo_do_danfse(10.51, y, 5.09, 0.63, "Contribui\u00e7\u00e3o Previdenci\u00e1ria - Retida", reais_do_danfse(nota$valor_retido_cp))
  # Com o PIS e a COFINS retidos (tpRetPisCofins 1), as contribuições retidas somam a CSLL, o PIS e a COFINS, e o PIS e a
  # COFINS de apuração própria saem zerados (a versão 1.02 da NT). A NT diz "= 1" e, "nos demais casos", o valor
  # informado, mesmo nos códigos de retenção do leiaute novo (3 a 9), que ela lista na mesma tabela: vale o texto dela.
  pis_cofins_retidos = identical(as.character(nota$retencao_pis_cofins), "1")
  retidas = nota$valor_retido_csll
  pis_proprio = nota$valor_pis
  cofins_propria = nota$valor_cofins
  if (pis_cofins_retidos) {
    parcelas = c(nota$valor_retido_csll, nota$valor_pis, nota$valor_cofins)
    retidas = if (all(is.na(parcelas))) NA else sum(parcelas, na.rm = TRUE)
    pis_proprio = 0
    cofins_propria = 0
  }
  campo_do_danfse(15.62, y, 5.09, 0.63, "Contribui\u00e7\u00f5es Sociais - Retidas", reais_do_danfse(retidas))
  y = y + 0.64
  if (!is.na(nota$competencia) && nota$competencia < DANFSE_SEM_PIS_E_COFINS_PROPRIOS_DESDE) {
    campo_do_danfse(0.30, y, 5.09, 0.63, "PIS - D\u00e9bito Apura\u00e7\u00e3o Pr\u00f3pria", reais_do_danfse(pis_proprio))
    campo_do_danfse(5.41, y, 5.09, 0.63, "COFINS - D\u00e9bito Apura\u00e7\u00e3o Pr\u00f3pria", reais_do_danfse(cofins_propria))
    campo_do_danfse(10.51, y, 10.19, 0.63, "Descri\u00e7\u00e3o Contrib. Sociais - Retidas",
                    conteudo_do_danfse(texto_do_codigo_do_danfse(nota, "retencao_pis_cofins"), tamanho = 35))
    y = y + 0.64
  }
  y
}

desenhar_ibs_cbs_do_danfse = function(nota, dps, informacao, y, especial) {
  titulo_do_bloco_do_danfse("TRIBUTA\u00c7\u00c3O IBS / CBS", y)
  cst = if (is.na(nota$cst_ibs_cbs)) NA else paste(nota$cst_ibs_cbs, "/", conteudo_do_danfse(nota$classificacao_ibs_cbs))
  campo_do_danfse(5.41, y, 5.09, 0.63, "CST / cClassTrib", conteudo_do_danfse(cst))
  uf_da_incidencia = municipio_com_a_uf(nota$incidencia_ibs_cbs_codigo_municipio)
  uf_da_incidencia = if (is.na(uf_da_incidencia)) NA_character_ else sub("^.* / ", "", uf_da_incidencia)
  partes = c(nota$indicador_operacao, nota$incidencia_ibs_cbs_codigo_municipio, nota$incidencia_ibs_cbs_municipio, uf_da_incidencia)
  campo_do_danfse(10.51, y, 10.19, 0.63,
                  "Indicador de Opera\u00e7\u00e3o / C\u00f3digo IBGE Incid\u00eancia / Munic\u00edpio Incid\u00eancia / Sigla UF",
                  conteudo_do_danfse(if (all(is.na(partes))) NA else paste(partes[!is.na(partes)], collapse = " / "), tamanho = 56))
  y = y + 0.64
  reducoes = c(texto_pelo_caminho(informacao, "IBSCBS/valores/uf/pRedAliqUF"), texto_pelo_caminho(informacao, "IBSCBS/valores/mun/pRedAliqMun"),
               texto_pelo_caminho(informacao, "IBSCBS/valores/fed/pRedAliqCBS"))
  campo_do_danfse(0.30, y, 5.09, 0.63, "Ajustes da Base de C\u00e1lculo",
                  reais_do_danfse(ajustes_da_base_do_ibs_cbs(nota, dps, informacao, especial)))
  campo_do_danfse(5.41, y, 5.09, 0.63, "Base de C\u00e1lculo Ap\u00f3s Ajustes", reais_do_danfse(nota$base_ibs_cbs))
  campo_do_danfse(10.51, y, 5.09, 0.63, "Red. Al\u00edquota IBS / Red. Al\u00edquota CBS",
                  if (all(is.na(reducoes))) "-" else paste(vapply(reducoes, percentual_do_danfse, character(1)), collapse = " / "))
  campo_do_danfse(15.62, y, 5.09, 0.63, "Al\u00edquota - IBS UF / IBS Mun",
                  if (is.na(nota$aliquota_ibs_uf)) "-" else paste(percentual_do_danfse(nota$aliquota_ibs_uf), "/",
                                                                  percentual_do_danfse(nota$aliquota_ibs_municipio)))
  y = y + 0.64
  campo_do_danfse(0.30, y, 5.09, 0.63, "Al\u00edq. Efetiva Municipal - IBS", percentual_do_danfse(nota$aliquota_efetiva_ibs_municipio))
  campo_do_danfse(5.41, y, 5.09, 0.63, "Valor Apurado Municipal - IBS", reais_do_danfse(nota$valor_ibs_municipio))
  campo_do_danfse(10.51, y, 5.09, 0.63, "Al\u00edq. Efetiva Estadual - IBS", percentual_do_danfse(nota$aliquota_efetiva_ibs_uf))
  campo_do_danfse(15.62, y, 5.09, 0.63, "Valor Apurado Estadual - IBS", reais_do_danfse(nota$valor_ibs_uf))
  y = y + 0.64
  campo_do_danfse(0.30, y, 5.09, 0.63, "Valor Total Apurado - IBS", reais_do_danfse(nota$valor_ibs))
  campo_do_danfse(5.41, y, 5.09, 0.63, "Al\u00edquota - CBS", percentual_do_danfse(nota$aliquota_cbs))
  campo_do_danfse(10.51, y, 5.09, 0.63, "Al\u00edquota Efetiva - CBS", percentual_do_danfse(nota$aliquota_efetiva_cbs))
  campo_do_danfse(15.62, y, 5.09, 0.63, "Valor Total Apurado - CBS", reais_do_danfse(nota$valor_cbs))
  y + 0.64
}

# Os ajustes da base do IBS e da CBS (a versão 1.03 da NT 008): no Padrão, o desconto incondicionado, o
# vCalcAjusteBCIBSCBS, o ISSQN, o PIS, a COFINS e o vAjusteBCIBSCBSComExt somados; no Especial, que não tem o ISSQN, o
# vCalcAjusteBCLocImoveis no lugar dele. A soma sai sem o sinal: a NT manda mostrar o valor sem ele, porque o ajuste do
# comércio exterior pode deixá-la negativa. Na nota do leiaute de antes da NT 009, o reembolso, repasse ou
# ressarcimento (vCalcReeRepRes) entra no lugar dos ajustes novos.
ajustes_da_base_do_ibs_cbs = function(nota, dps, informacao, especial) {
  ajuste_do_ibs_cbs = as.numeric(texto_pelo_caminho(informacao, "IBSCBS/valores/vCalcAjusteBCIBSCBS"))
  reembolso_do_leiaute_antigo = as.numeric(texto_pelo_caminho(informacao, "IBSCBS/valores/vCalcReeRepRes"))
  ajuste_do_comercio_exterior = as.numeric(texto_pelo_caminho(dps, "valores/vAjusteBC/vAjusteBCIBSCBSComExt"))
  if (especial) {
    ajuste_da_locacao = as.numeric(texto_pelo_caminho(informacao, "IBSCBS/valores/vCalcAjusteBCLocImoveis"))
    parcelas_dos_ajustes = c(nota$desconto_incondicionado, ajuste_do_ibs_cbs, ajuste_da_locacao, reembolso_do_leiaute_antigo,
                             nota$valor_pis, nota$valor_cofins, ajuste_do_comercio_exterior)
  } else {
    parcelas_dos_ajustes = c(nota$desconto_incondicionado, ajuste_do_ibs_cbs, reembolso_do_leiaute_antigo, nota$valor_issqn,
                             nota$valor_pis, nota$valor_cofins, ajuste_do_comercio_exterior)
  }
  if (all(is.na(parcelas_dos_ajustes))) {
    return(NA_real_)
  }
  abs(sum(parcelas_dos_ajustes, na.rm = TRUE))
}

# O bloco do Simples Nacional (a versão 1.03 da NT 008): a receita bruta e, quando a nota traz algum, a alíquota e o
# valor do IBS e da CBS no Simples. Some quando o prestador não é optante (a nota 5 do item 2.4.5). Nenhum desses
# campos está no leiaute 1.02: saem com o traço até o leiaute trazê-los.
desenhar_simples_nacional_do_danfse = function(nota, informacao, y) {
  opcao_pelo_simples = as.character(nota$prestador_simples_nacional)
  if (is.na(opcao_pelo_simples) || opcao_pelo_simples == "1") {
    return(y)
  }
  titulo_do_bloco_do_danfse("SIMPLES NACIONAL", y)
  campo_do_danfse(5.41, y, 5.09, 0.63, "Receita Bruta no Simples Nacional",
                  reais_do_danfse(texto_pelo_caminho(informacao, "IBSCBS/valores/vReceitaBrutaSN")))
  y = y + 0.64
  aliquota_do_ibs = texto_pelo_caminho(informacao, "IBSCBS/totCIBS/gTribSN/pIBSSN")
  valor_do_ibs = texto_pelo_caminho(informacao, "IBSCBS/totCIBS/gTribSN/vIBSSN")
  aliquota_da_cbs = texto_pelo_caminho(informacao, "IBSCBS/totCIBS/gTribSN/pCBSSN")
  valor_da_cbs = texto_pelo_caminho(informacao, "IBSCBS/totCIBS/gTribSN/vCBSSN")
  if (all(is.na(c(aliquota_do_ibs, valor_do_ibs, aliquota_da_cbs, valor_da_cbs)))) {
    return(y)
  }
  campo_do_danfse(0.30, y, 5.09, 0.63, "Al\u00edq. Total do IBS no Simples Nacional", percentual_do_danfse(aliquota_do_ibs))
  campo_do_danfse(5.41, y, 5.09, 0.63, "Valor Apurado do IBS no Simples Nacional", reais_do_danfse(valor_do_ibs))
  campo_do_danfse(10.51, y, 5.09, 0.63, "Al\u00edq. da CBS no Simples Nacional", percentual_do_danfse(aliquota_da_cbs))
  campo_do_danfse(15.62, y, 5.09, 0.63, "Valor Apurado da CBS no Simples Nacional", reais_do_danfse(valor_da_cbs))
  y + 0.64
}

# Os totais: no Especial, "VALOR DA OPER. / FORNECIMENTO" e só as retenções federais, porque a operação não tem o
# ISSQN (o item 3.4.1).
desenhar_totais_do_danfse = function(nota, y, especial) {
  titulo_do_bloco_do_danfse("VALOR TOTAL DA NFS-E", y, 0.67)
  if (especial) {
    titulo_do_valor_da_operacao = "VALOR DA OPER. / FORNECIMENTO"
    titulo_das_retencoes = "Total das Reten\u00e7\u00f5es Federais"
  } else {
    titulo_do_valor_da_operacao = "VALOR DA OPERA\u00c7\u00c3O / SERVI\u00c7O"
    titulo_das_retencoes = "Total das Reten\u00e7\u00f5es (ISSQN / Federais)"
  }
  campo_do_danfse(5.41, y, 5.09, 0.67, titulo_do_valor_da_operacao, reais_do_danfse(nota$valor_servico), tamanho_do_titulo = 7)
  campo_do_danfse(10.51, y, 5.09, 0.67, "Desconto Incondicionado", reais_do_danfse(nota$desconto_incondicionado))
  campo_do_danfse(15.62, y, 5.09, 0.67, "Desconto Condicionado", reais_do_danfse(nota$desconto_condicionado))
  y = y + 0.69
  ibs_cbs = if (is.na(nota$valor_ibs) && is.na(nota$valor_cbs)) NA else sum(c(nota$valor_ibs, nota$valor_cbs), na.rm = TRUE)
  campo_do_danfse(0.30, y, 5.09, 0.67, titulo_das_retencoes, reais_do_danfse(nota$valor_total_retido))
  campo_do_danfse(5.41, y, 5.09, 0.67, "VALOR L\u00cdQUIDO DA NFS-e", reais_do_danfse(nota$valor_liquido), tamanho_do_titulo = 7)
  campo_do_danfse(10.51, y, 5.09, 0.67, "Total do IBS/CBS", reais_do_danfse(ibs_cbs))
  campo_do_danfse(15.62, y, 5.09, 0.67, "VALOR L\u00cdQUIDO DA NFS-e + IBS/CBS", reais_do_danfse(nota$valor_total_com_ibs_cbs),
                  sombreado = TRUE, tamanho_do_titulo = 7)
  y + 0.69
}

# A inscrição imobiliária: a da obra ou a do imóvel. No leiaute da NT 009 ela fica em cada unidade imobiliária do imóvel
# (o gUnidImob, até 99), e a NT 008 não diz como mostrar várias: entram todas, separadas por vírgula.
inscricao_imobiliaria_do_danfse = function(dps) {
  inscricao_da_obra_ou_do_imovel = texto_pelo_caminho(dps, "serv/obra/inscImobFisc|IBSCBS/imovel/inscImobFisc")
  if (!is.na(inscricao_da_obra_ou_do_imovel)) {
    return(inscricao_da_obra_ou_do_imovel)
  }
  inscricoes_das_unidades = xml2::xml_text(xml2::xml_find_all(dps, caminho_pelo_nome_local("IBSCBS/imovel/gUnidImob/inscImobFisc")))
  if (length(inscricoes_das_unidades) == 0) {
    return(NA_character_)
  }
  paste(unique(inscricoes_das_unidades), collapse = ", ")
}

# O texto de todos os campos do caminho, separados por vírgula (NA quando a nota não tem nenhum).
textos_de_todos_do_danfse = function(dps, caminho) {
  textos_do_caminho = xml2::xml_text(xml2::xml_find_all(dps, caminho_pelo_nome_local(caminho)))
  if (length(textos_do_caminho) == 0) {
    return(NA_character_)
  }
  paste(textos_do_caminho, collapse = ", ")
}

# As informações complementares (o item 2.4.5 e, no Especial, o 3.4.1), na ordem da NT e separadas por "|", com a linha
# fixa dos totais aproximados dos tributos depois. O Especial só tem as do contribuinte, da substituição, do documento
# de referência, do documento técnico e do pedido. A obra e o imóvel vêm campo a campo, com "Inf. Obra - " e
# "Inf. Imóvel - " na frente (as notas 9 e 10).
desenhar_informacoes_do_danfse = function(nota, dps, y, especial, com_canhoto) {
  titulo_do_bloco_do_danfse("INFORMA\u00c7\u00d5ES COMPLEMENTARES", y, 0.39)
  informacoes = informacoes_complementares_do_danfse(nota, dps, especial)
  linhas_que_cabem = max(0, linhas_das_informacoes_na_pagina(y, com_canhoto))
  linhas_das_informacoes = linhas_das_informacoes_complementares(informacoes$contribuinte, informacoes$demais, linhas_que_cabem)
  for (numero_da_linha in seq_along(linhas_das_informacoes)) {
    desenhar_texto(linhas_das_informacoes[numero_da_linha], 0.40, y + 0.45 + (numero_da_linha - 1) * 0.29, tamanho = 7)
  }
  desenhar_texto(texto_dos_tributos_aproximados(dps), 0.40, y + 0.45 + length(linhas_das_informacoes) * 0.29, tamanho = 7)
}

# O xInfComp (`contribuinte`) e as demais informações complementares, na ordem da NT, cada uma com o rótulo.
informacoes_complementares_do_danfse = function(nota, dps, especial) {
  informacao_do_contribuinte = rotulo_do_danfse("Inf. Cont.:", texto_pelo_caminho(dps, "serv/infoCompl/xInfComp"))
  substituida = rotulo_do_danfse("NFS-e Subst.:", texto_pelo_caminho(dps, "subst/chSubstda"))
  documento_de_referencia = rotulo_do_danfse("Doc. Ref.:", texto_pelo_caminho(dps, "serv/infoCompl/docRef"))
  documento_tecnico = rotulo_do_danfse("Doc. Tec.:", texto_pelo_caminho(dps, "serv/infoCompl/idDocTec"))
  numero_do_pedido = rotulo_do_danfse("N\u00fam. Ped.:", texto_pelo_caminho(dps, "serv/infoCompl/xPed"))
  itens_do_pedido = rotulo_do_danfse("Item Ped.:", textos_de_todos_do_danfse(dps, "serv/infoCompl/gItemPed/xItemPed"))
  if (especial) {
    demais_informacoes = c(substituida, documento_de_referencia, documento_tecnico, numero_do_pedido, itens_do_pedido)
  } else {
    demais_informacoes = c(
      substituida,
      documento_de_referencia,
      rotulo_do_danfse("Inf. Obra - C\u00f3d. Obra:", texto_pelo_caminho(dps, "serv/obra/cObra")),
      rotulo_do_danfse("Inf. Obra - CIB:", texto_pelo_caminho(dps, "serv/obra/cCIB")),
      rotulo_do_danfse("Inf. Obra - CEP:", texto_pelo_caminho(dps, "serv/obra/end/CEP")),
      rotulo_do_danfse("Inf. Obra - CEP Ext.:", texto_pelo_caminho(dps, "serv/obra/end/endExt/cEndPost")),
      rotulo_do_danfse("Inf. Im\u00f3vel - CIB:", textos_de_todos_do_danfse(dps, "IBSCBS/imovel/cCIB|IBSCBS/imovel/gUnidImob/cCIB")),
      rotulo_do_danfse("Inf. Im\u00f3vel - CEP:",
                       textos_de_todos_do_danfse(dps, "IBSCBS/imovel/end/CEP|IBSCBS/imovel/gUnidImob/end/CEP")),
      rotulo_do_danfse("Insc. Imob.:", inscricao_imobiliaria_do_danfse(dps)),
      rotulo_do_danfse("Cod. Evt.:", texto_pelo_caminho(dps, "serv/atvEvento/idAtvEvt")),
      documento_tecnico,
      numero_do_pedido,
      itens_do_pedido,
      rotulo_do_danfse("Inf. A. T. Mun.:", nota$outras_informacoes)
    )
  }
  list(contribuinte = informacao_do_contribuinte, demais = demais_informacoes[!is.na(demais_informacoes)])
}

LIMITE_DAS_INFORMACOES_COMPLEMENTARES = 1997

# As linhas das informações complementares. O texto vai até 1997 caracteres, e o que não cabe sai do xInfComp, que a NT
# manda abreviar "priorizando os demais" (o item 2.4.5): primeiro no limite de caracteres, depois no espaço que sobra na
# página. Só quando os demais sozinhos não cabem é que o fim deles sai, com reticências.
linhas_das_informacoes_complementares = function(informacao_do_contribuinte, demais_informacoes, linhas_que_cabem) {
  texto_dos_demais = paste(demais_informacoes, collapse = " | ")
  texto_completo = paste(c(informacao_do_contribuinte[!is.na(informacao_do_contribuinte)], demais_informacoes), collapse = " | ")
  linhas_do_texto_completo = quebrar_texto(texto_completo, 20.2, 7)
  if (nchar(texto_completo) <= LIMITE_DAS_INFORMACOES_COMPLEMENTARES && length(linhas_do_texto_completo) <= linhas_que_cabem) {
    return(linhas_do_texto_completo)
  }
  if (!is.na(informacao_do_contribuinte)) {
    # O maior pedaço do xInfComp que ainda deixa tudo caber, achado pela metade do intervalo a cada passo.
    menor_tamanho = 0
    maior_tamanho = nchar(informacao_do_contribuinte) - 1
    while (menor_tamanho < maior_tamanho) {
      tamanho_testado = ceiling((menor_tamanho + maior_tamanho) / 2)
      texto_testado = informacoes_com_o_contribuinte_abreviado(informacao_do_contribuinte, tamanho_testado, texto_dos_demais)
      texto_testado_cabe = nchar(texto_testado) <= LIMITE_DAS_INFORMACOES_COMPLEMENTARES + 3 &&
        length(quebrar_texto(texto_testado, 20.2, 7)) <= linhas_que_cabem
      if (texto_testado_cabe) {
        menor_tamanho = tamanho_testado
      } else {
        maior_tamanho = tamanho_testado - 1
      }
    }
    if (menor_tamanho > nchar("Inf. Cont.: ")) {
      texto_abreviado = informacoes_com_o_contribuinte_abreviado(informacao_do_contribuinte, menor_tamanho, texto_dos_demais)
      return(quebrar_texto(texto_abreviado, 20.2, 7))
    }
  }
  if (nchar(texto_dos_demais) > LIMITE_DAS_INFORMACOES_COMPLEMENTARES) {
    texto_dos_demais = paste0(substr(texto_dos_demais, 1, LIMITE_DAS_INFORMACOES_COMPLEMENTARES), "...")
  }
  linhas_com_reticencias(quebrar_texto(texto_dos_demais, 20.2, 7), linhas_que_cabem, 20.2)
}

# O xInfComp nos primeiros caracteres, com reticências, seguido das demais informações.
informacoes_com_o_contribuinte_abreviado = function(informacao_do_contribuinte, tamanho, texto_dos_demais) {
  contribuinte_abreviado = paste0(substr(informacao_do_contribuinte, 1, tamanho), "...")
  if (texto_dos_demais == "") {
    return(contribuinte_abreviado)
  }
  paste(contribuinte_abreviado, texto_dos_demais, sep = " | ")
}

rotulo_do_danfse = function(rotulo, valor) {
  if (is.na(valor)) {
    return(NA_character_)
  }
  paste(rotulo, valor)
}

# A linha fixa dos totais aproximados dos tributos (a nota 12 do item 2.4.5): em reais ou em percentual, como a DPS
# traz, ou, no prestador do Simples Nacional, a alíquota dele (o pTotTribSN).
texto_dos_tributos_aproximados = function(dps) {
  aliquota_do_simples = texto_pelo_caminho(dps, "valores/trib/totTrib/pTotTribSN")
  if (!is.na(aliquota_do_simples)) {
    return(paste0("Al\u00edquota no Simples Nacional: ", numero_brasileiro(as.numeric(aliquota_do_simples)), "%"))
  }
  federais = tributo_aproximado_da_esfera(dps, "Fed")
  estaduais = tributo_aproximado_da_esfera(dps, "Est")
  municipais = tributo_aproximado_da_esfera(dps, "Mun")
  paste0("Totais Aproximados dos Tributos cfe. Lei n\u00ba 12.741/2012: Federais: ", federais, "; Estaduais: ", estaduais,
         "; Municipais: ", municipais)
}

# O tributo aproximado de uma esfera (Fed, Est ou Mun): o valor em reais ou o percentual, o que a DPS trouxer.
tributo_aproximado_da_esfera = function(dps, esfera) {
  valor_em_reais = texto_pelo_caminho(dps, paste0("valores/trib/totTrib/vTotTrib/vTotTrib", esfera))
  if (!is.na(valor_em_reais)) {
    return(paste("R$", numero_brasileiro(as.numeric(valor_em_reais))))
  }
  percentual = texto_pelo_caminho(dps, paste0("valores/trib/totTrib/pTotTrib/pTotTrib", esfera))
  if (!is.na(percentual)) {
    return(paste0(numero_brasileiro(as.numeric(percentual)), "%"))
  }
  "-"
}

desenhar_canhoto_do_danfse = function(nota) {
  desenhar_linha(0.30, 28.10, 20.70, 28.10, espessura = ESPESSURA_DE_MEIO_PONTO)
  campo_do_danfse(0.30, 28.10, 5.09, 0.67, "DATA CIENTIFICA\u00c7\u00c3O:", NULL, tamanho_do_titulo = 7)
  campo_do_danfse(5.41, 28.10, 5.09, 0.67, "IDENTIFICA\u00c7\u00c3O E ASSINATURA", NULL, tamanho_do_titulo = 7)
  campo_do_danfse(10.51, 28.10, 10.19, 0.67, "N\u00ba NFS-e / CHAVE NFS-e", paste(nota$numero, "/", nota$chave), tamanho_do_titulo = 7)
}
