# Baixa a Relação de Serviços Web de cada portal e grava as duas tabelas de endereços que vão dentro do pacote
# (inst/extdata/tabelas/servicos_sefaz.csv e autorizadores_sefaz.csv). Uso, na raiz do repositório:
#   Rscript ferramentas/gerar_servicos_sefaz.R
# Precisa de internet e dos pacotes httr2 e xml2.
#
# Fontes:
# - NF-e: a Relação de Serviços Web do Portal da NF-e, a de homologação e a de produção (o autorizador de cada UF,
#   o Ambiente Nacional e as SEFAZ virtuais).
# - NFC-e: o Portal da NFC-e (mantido pela SVRS) e a página da SEFAZ-MG; só a homologação.
# - CT-e: a Relação de Serviços Web do Portal do CT-e; só a homologação.
# - MDF-e: o Portal do MDF-e (SVRS); só a homologação.
# A produção entra documento por documento, quando ele é liberado em produção no pacote (DOCUMENTOS_EM_PRODUCAO, em
# R/sefaz.R): a NF-e desde 01/12/2026.

PASTA_DAS_TABELAS = "inst/extdata/tabelas"

# ---- serviços web da SEFAZ ----

PAGINA_DOS_SERVICOS_DE_HOMOLOGACAO = "https://hom.nfe.fazenda.gov.br/portal/webServices.aspx"
PAGINA_DOS_SERVICOS_DE_PRODUCAO = "https://www.nfe.fazenda.gov.br/portal/webServices.aspx"
SIGLAS_DAS_UFS = c("AC", "AL", "AM", "AP", "BA", "CE", "DF", "ES", "GO", "MA", "MG", "MS", "MT", "PA", "PB", "PE", "PI",
                   "PR", "RJ", "RN", "RO", "RR", "RS", "SC", "SE", "SP", "TO")
# Antes das tabelas, a página diz que UFs usam cada SEFAZ virtual, num elemento com este id.
LISTAS_DE_UFS_DA_PAGINA = utils::read.table(header = TRUE, sep = ";", strip.white = TRUE, stringsAsFactors = FALSE, text = "
id                                               ; autorizador ; uso
ctl00_ContentPlaceHolder1_lblUsuariosSVAN         ; SVAN        ; todos os serviços
ctl00_ContentPlaceHolder1_lblUsuarioSVRS_ConsCad  ; SVRS        ; consulta de cadastro
ctl00_ContentPlaceHolder1_lblUsuarioSVRS_DemServ  ; SVRS        ; demais serviços
ctl00_ContentPlaceHolder1_lblUsuariosSVCAN        ; SVC-AN      ; contingência
ctl00_ContentPlaceHolder1_lblUsuariosSVCRS        ; SVC-RS      ; contingência
")

# A Relação de Serviços Web: uma tabela por autorizador (a legenda traz a sigla entre parênteses, como
# "Sefaz Amazonas - (AM)"), com o serviço, a versão e o endereço. A UF com tabela própria usa a própria SEFAZ em
# todos os serviços; as outras, as SEFAZ virtuais que a página lista.
baixar_servicos_da_sefaz = function(endereco_da_pagina, ambiente) {
  pedido_da_pagina = httr2::req_timeout(httr2::request(endereco_da_pagina), 120)
  pagina = xml2::read_html(httr2::resp_body_raw(httr2::req_perform(pedido_da_pagina)))
  servicos = data.frame()
  for (tabela_do_autorizador in xml2::xml_find_all(pagina, "//table[caption]")) {
    legenda = trimws(xml2::xml_text(xml2::xml_find_first(tabela_do_autorizador, "caption")))
    autorizador = sub("^.*\\((.*)\\)$", "\\1", legenda)
    for (linha in xml2::xml_find_all(tabela_do_autorizador, ".//tr[td]")) {
      celulas = trimws(xml2::xml_text(xml2::xml_find_all(linha, "td")))
      if (length(celulas) == 3 && nzchar(celulas[3])) {
        servicos = rbind(servicos, data.frame(documento = "NF-e", ambiente = ambiente, autorizador = autorizador,
                                              servico = celulas[1], versao = celulas[2], endereco = celulas[3]))
      }
    }
  }
  if (nrow(servicos) == 0 || !all(startsWith(servicos$endereco, "https://"))) {
    stop("A Relação de Serviços Web mudou de formato: ", endereco_da_pagina, call. = FALSE)
  }
  ufs_com_sefaz_propria = intersect(SIGLAS_DAS_UFS, servicos$autorizador)
  autorizadores = data.frame(documento = "NF-e", ambiente = ambiente, uf = ufs_com_sefaz_propria,
                             uso = "todos os serviços", autorizador = ufs_com_sefaz_propria)
  for (numero_da_lista in seq_len(nrow(LISTAS_DE_UFS_DA_PAGINA))) {
    lista = LISTAS_DE_UFS_DA_PAGINA[numero_da_lista, ]
    elemento = xml2::xml_find_first(pagina, paste0("//*[@id='", lista$id, "']"))
    if (inherits(elemento, "xml_missing")) {
      stop("A Relação de Serviços Web não traz mais a lista ", lista$id, ": ", endereco_da_pagina, call. = FALSE)
    }
    ufs_da_lista = trimws(strsplit(xml2::xml_text(elemento), ",")[[1]])
    if (!all(ufs_da_lista %in% SIGLAS_DAS_UFS)) {
      stop("A lista ", lista$id, " traz o que não é UF: ", xml2::xml_text(elemento), call. = FALSE)
    }
    autorizadores = rbind(autorizadores, data.frame(documento = "NF-e", ambiente = ambiente, uf = ufs_da_lista,
                                                    uso = lista$uso, autorizador = lista$autorizador))
  }
  list(
    servicos = servicos[order(servicos$autorizador, servicos$servico), ],
    autorizadores = autorizadores[order(autorizadores$uf, autorizadores$uso), ]
  )
}

# A NFC-e tem endereços próprios em quase toda UF, publicados no Portal da NFC-e (mantido pela SVRS), uma tabela por
# autorizador e ambiente, com a legenda "SEFAZ Amazonas (AM) - Homologação". MG tem NFC-e própria que esse portal não
# lista: os endereços dela vêm da página da SEFAZ-MG.
PAGINA_DOS_SERVICOS_DA_NFCE = "https://dfe-portal.svrs.rs.gov.br/Nfce/Servicos"
PAGINA_DOS_SERVICOS_DA_NFCE_DE_MG = "https://portalsped.fazenda.mg.gov.br/spedmg/nfce/web-services/"
# Os nomes de serviço da página de MG, nos nomes que o Portal da NFC-e usa.
SERVICO_PELO_NOME_DE_MG = c(
  "Recepção Evento" = "RecepcaoEvento", "Consulta" = "NFeConsultaProtocolo", "Status Serviço" = "NFeStatusServico",
  "Inutilização" = "NFeInutilizacao", "Autorização" = "NFeAutorizacao", "Retorno Autorização" = "NFeRetAutorizacao"
)
NOME_DE_CADA_AMBIENTE = c(homologacao = "Homologação", producao = "Produção")

# Os portais que a SVRS mantém (NFC-e, MDF-e): uma tabela por autorizador e ambiente, com a legenda
# "SEFAZ Amazonas (AM) - Homologação" e as linhas com o serviço, a versão e o endereço.
servicos_do_portal_da_svrs = function(endereco_da_pagina, documento, ambiente) {
  nome_do_ambiente = NOME_DE_CADA_AMBIENTE[[ambiente]]
  pagina = xml2::read_html(httr2::resp_body_raw(httr2::req_perform(httr2::req_timeout(httr2::request(endereco_da_pagina), 120))))
  servicos = data.frame()
  for (tabela_do_autorizador in xml2::xml_find_all(pagina, "//table[caption]")) {
    legenda = trimws(gsub("\\s+", " ", xml2::xml_text(xml2::xml_find_first(tabela_do_autorizador, "caption"))))
    if (!endsWith(legenda, paste0("- ", nome_do_ambiente))) {
      next
    }
    autorizador = sub("^.*\\((.*)\\) - .*$", "\\1", legenda)
    for (linha in xml2::xml_find_all(tabela_do_autorizador, ".//tr[td]")) {
      celulas = trimws(xml2::xml_text(xml2::xml_find_all(linha, "td")))
      if (length(celulas) >= 4 && startsWith(celulas[4], "https://")) {
        servicos = rbind(servicos, data.frame(documento = documento, ambiente = ambiente, autorizador = autorizador,
                                              servico = celulas[2], versao = celulas[3], endereco = celulas[4]))
      }
    }
  }
  servicos
}

baixar_servicos_da_nfce = function(ambiente) {
  nome_do_ambiente = NOME_DE_CADA_AMBIENTE[[ambiente]]
  servicos = servicos_do_portal_da_svrs(PAGINA_DOS_SERVICOS_DA_NFCE, "NFC-e", ambiente)
  # MG: a página tem uma tabela por ambiente, logo depois do título "Ambiente de Homologação:"; ela não diz a versão.
  pagina_de_mg = xml2::read_html(httr2::resp_body_raw(httr2::req_perform(httr2::req_timeout(httr2::request(PAGINA_DOS_SERVICOS_DA_NFCE_DE_MG), 120))))
  for (tabela_de_mg in xml2::xml_find_all(pagina_de_mg, "//table")) {
    titulo = xml2::xml_find_first(tabela_de_mg, "preceding::*[self::h1 or self::h2 or self::h3 or self::h4 or self::strong][1]")
    if (!grepl(paste0("Ambiente de ", nome_do_ambiente), xml2::xml_text(titulo))) {
      next
    }
    for (linha in xml2::xml_find_all(tabela_de_mg, ".//tr[td]")) {
      celulas = trimws(xml2::xml_text(xml2::xml_find_all(linha, "td")))
      servico = unname(SERVICO_PELO_NOME_DE_MG[celulas[1]])
      if (length(celulas) == 2 && !is.na(servico)) {
        servicos = rbind(servicos, data.frame(documento = "NFC-e", ambiente = ambiente, autorizador = "MG",
                                              servico = servico, versao = NA, endereco = celulas[2]))
      }
    }
  }
  if (nrow(servicos) == 0 || !all(startsWith(servicos$endereco, "https://")) || !("MG" %in% servicos$autorizador) ||
      !("SVRS" %in% servicos$autorizador)) {
    stop("A página de serviços da NFC-e (do Portal ou de MG) mudou de formato", call. = FALSE)
  }
  # As UFs com autorizador próprio usam o dele; as outras, a SVRS. O Portal da NFC-e não lista as UFs da SVRS: em
  # homologação (03/11/2026) ela respondeu a todas as outras 19 e recusou (410) as 8 de autorizador próprio.
  ufs_com_sefaz_propria = intersect(SIGLAS_DAS_UFS, servicos$autorizador)
  ufs_da_svrs = setdiff(SIGLAS_DAS_UFS, ufs_com_sefaz_propria)
  autorizadores = data.frame(documento = "NFC-e", ambiente = ambiente, uf = c(ufs_com_sefaz_propria, ufs_da_svrs),
                             uso = "todos os serviços", autorizador = c(ufs_com_sefaz_propria, rep("SVRS", length(ufs_da_svrs))))
  list(
    servicos = servicos[order(servicos$autorizador, servicos$servico), ],
    autorizadores = autorizadores[order(autorizadores$uf), ]
  )
}

# O MDF-e tem um autorizador só, a SVRS, para todas as UFs; a página dela segue o molde da NFC-e.
PAGINA_DOS_SERVICOS_DO_MDFE = "https://dfe-portal.svrs.rs.gov.br/Mdfe/Servicos"

baixar_servicos_do_mdfe = function(ambiente) {
  servicos = servicos_do_portal_da_svrs(PAGINA_DOS_SERVICOS_DO_MDFE, "MDF-e", ambiente)
  if (nrow(servicos) == 0 || !identical(unique(servicos$autorizador), "SVRS")) {
    stop("A página de serviços do MDF-e mudou de formato: ", PAGINA_DOS_SERVICOS_DO_MDFE, call. = FALSE)
  }
  list(
    servicos = servicos[order(servicos$servico), ],
    autorizadores = data.frame(documento = "MDF-e", ambiente = ambiente, uf = SIGLAS_DAS_UFS, uso = "todos os serviços",
                               autorizador = "SVRS")
  )
}

# A Relação de Serviços Web do Portal do CT-e, no molde da do Portal da NF-e. A legenda das SEFAZ virtuais traz duas
# siglas ("Sefaz Virtual Rio Grande do Sul - (SVRS) e Sefaz Virtual de Contingência do RS (SVC-RS)"): vale a primeira.
PAGINA_DOS_SERVICOS_DO_CTE_DE_HOMOLOGACAO = "https://hom.cte.fazenda.gov.br/portal/webServices.aspx"
LISTAS_DE_UFS_DA_PAGINA_DO_CTE = utils::read.table(header = TRUE, sep = ";", strip.white = TRUE, stringsAsFactors = FALSE, text = "
id                                         ; autorizador
ctl00_ContentPlaceHolder1_lblUsuariosSVSP   ; SVSP
ctl00_ContentPlaceHolder1_lblUsuarioSVRS    ; SVRS
")

baixar_servicos_do_cte = function(endereco_da_pagina, ambiente) {
  pagina = xml2::read_html(httr2::resp_body_raw(httr2::req_perform(httr2::req_timeout(httr2::request(endereco_da_pagina), 120))))
  servicos = data.frame()
  for (tabela_do_autorizador in xml2::xml_find_all(pagina, "//table[caption]")) {
    legenda = trimws(gsub("\\s+", " ", xml2::xml_text(xml2::xml_find_first(tabela_do_autorizador, "caption"))))
    autorizador = sub("^[^(]*\\(([^)]*)\\).*$", "\\1", legenda)
    for (linha in xml2::xml_find_all(tabela_do_autorizador, ".//tr[td]")) {
      celulas = trimws(xml2::xml_text(xml2::xml_find_all(linha, "td")))
      # O endereço do QR-Code não é um serviço web: é o que vai no QR-Code impresso no DACTE, e MS e PR o publicam com
      # http:// (sem a exceção, esses dois ficavam sem QR-Code).
      endereco_aceito = length(celulas) == 3 &&
        (startsWith(celulas[3], "https://") || (celulas[1] == "qrcode" && startsWith(celulas[3], "http://")))
      if (endereco_aceito) {
        servicos = rbind(servicos, data.frame(documento = "CT-e", ambiente = ambiente, autorizador = autorizador,
                                              servico = celulas[1], versao = celulas[2], endereco = celulas[3]))
      }
    }
  }
  ufs_com_sefaz_propria = intersect(SIGLAS_DAS_UFS, servicos$autorizador)
  autorizadores = data.frame(documento = "CT-e", ambiente = ambiente, uf = ufs_com_sefaz_propria,
                             uso = "todos os serviços", autorizador = ufs_com_sefaz_propria)
  for (numero_da_lista in seq_len(nrow(LISTAS_DE_UFS_DA_PAGINA_DO_CTE))) {
    lista = LISTAS_DE_UFS_DA_PAGINA_DO_CTE[numero_da_lista, ]
    elemento = xml2::xml_find_first(pagina, paste0("//*[@id='", lista$id, "']"))
    if (inherits(elemento, "xml_missing")) {
      stop("A Relação de Serviços Web do CT-e não traz mais a lista ", lista$id, ": ", endereco_da_pagina, call. = FALSE)
    }
    ufs_da_lista = trimws(strsplit(xml2::xml_text(elemento), ",")[[1]])
    autorizadores = rbind(autorizadores, data.frame(documento = "CT-e", ambiente = ambiente, uf = ufs_da_lista,
                                                    uso = "todos os serviços", autorizador = lista$autorizador))
  }
  if (nrow(servicos) == 0 || !setequal(autorizadores$uf, SIGLAS_DAS_UFS) || anyDuplicated(autorizadores$uf) > 0) {
    stop("A Relação de Serviços Web do CT-e mudou de formato: ", endereco_da_pagina, call. = FALSE)
  }
  list(
    servicos = servicos[order(servicos$autorizador, servicos$servico), ],
    autorizadores = autorizadores[order(autorizadores$uf), ]
  )
}

# ---- gravar ----

gravar_tabela = function(tabela_para_gravar, nome_da_tabela) {
  rownames(tabela_para_gravar) = NULL
  for (nome_da_coluna in names(tabela_para_gravar)) {
    if (is.character(tabela_para_gravar[[nome_da_coluna]])) {
      tabela_para_gravar[[nome_da_coluna]] = gsub("\\s*[\r\n]+\\s*", " ", tabela_para_gravar[[nome_da_coluna]])
    }
  }
  conexao_com_o_arquivo = file(file.path(PASTA_DAS_TABELAS, paste0(nome_da_tabela, ".csv")), open = "wb")
  utils::write.csv(tabela_para_gravar, conexao_com_o_arquivo, row.names = FALSE, na = "", eol = "\n")
  close(conexao_com_o_arquivo)
  cat(sprintf("%-20s %4d linhas\n", nome_da_tabela, nrow(tabela_para_gravar)))
}

servicos = baixar_servicos_da_sefaz(PAGINA_DOS_SERVICOS_DE_HOMOLOGACAO, "homologacao")
for (servicos_do_documento in list(baixar_servicos_da_sefaz(PAGINA_DOS_SERVICOS_DE_PRODUCAO, "producao"),
                                   baixar_servicos_da_nfce("homologacao"),
                                   baixar_servicos_do_cte(PAGINA_DOS_SERVICOS_DO_CTE_DE_HOMOLOGACAO, "homologacao"),
                                   baixar_servicos_do_mdfe("homologacao"))) {
  servicos$servicos = rbind(servicos$servicos, servicos_do_documento$servicos)
  servicos$autorizadores = rbind(servicos$autorizadores, servicos_do_documento$autorizadores)
}
gravar_tabela(servicos$servicos, "servicos_sefaz")
gravar_tabela(servicos$autorizadores, "autorizadores_sefaz")
