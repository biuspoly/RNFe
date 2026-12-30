test_that("o CODE-128C da chave sai como o exemplo do Manual do DANFE (09758364, d\u00edgito 48)", {
  # O item 2.2 do Anexo II do MOC 7.0: START C, 09, 75, 83, 64, DV 48 e STOP, em larguras de barra e espaço.
  esperado = "2 1 1 2 3 2 2 2 1 2 1 3 2 4 1 2 1 1 1 1 4 2 1 2 1 1 1 4 2 2 3 1 3 1 2 1 2 3 3 1 1 1 2"
  expect_identical(paste(larguras_do_codigo_128("09758364"), collapse = " "), esperado)
  expect_identical(utils::tail(valores_do_codigo_128("09758364"), 1), 48)
  # Cada símbolo tem 11 módulos; a parada, 13.
  expect_equal(sum(larguras_do_codigo_128("35261011222333000181550010000010011123456785")), (1 + 22 + 1) * 11 + 13)
})

test_that("a chave com o CNPJ alfanum\u00e9rico: o modelo h\u00edbrido C e A da NT Conjunta 2025.001", {
  valores = valores_do_codigo_128("23261012ABC34501DE35550020000000421876543213")
  # Início C, os pares, CODE A (101), as letras e o algarismo que sobra no A (ASCII menos 32), CODE C (99) diante de
  # quatro algarismos ou mais.
  expect_identical(valores[1:17], c(105, 23, 26, 10, 12, 101, 33, 34, 35, 19, 99, 45, 1, 101, 36, 37, 99))
  digito = (valores[1] + sum(valores[2:(length(valores) - 1)] * seq_len(length(valores) - 2))) %% 103
  expect_identical(utils::tail(valores, 1), digito)
  expect_error(valores_do_codigo_128("35261a"), "mai\u00fasculas")
})

test_that("os n\u00fameros, os documentos e a chave no formato do DANFE", {
  expect_identical(numero_brasileiro(c(1234.5, 0.1, -5.5, NA)), c("1.234,50", "0,10", "-5,50", ""))
  expect_identical(numero_brasileiro(c(10, 1.2345, 1234567.891), 2, 4), c("10,00", "1,2345", "1.234.567,891"))
  expect_identical(documento_formatado(c("11222333000181", "12ABC34501DE35", "12345678909", NA)),
                   c("11.222.333/0001-81", "12.ABC.345/01DE-35", "123.456.789-09", ""))
  expect_identical(chave_em_blocos("35261011222333000181550010000010011123456785"),
                   "3526 1011 2223 3300 0181 5500 1000 0010 0111 2345 6785")
  expect_identical(numero_da_nota_formatado("1001"), "000.001.001")
})

test_that("o DANFE da NF-e: uma folha com o que o XML traz, e as folhas adicionais quando os itens n\u00e3o cabem", {
  skip_if_not_installed("pdftools")
  arquivo = tempfile(fileext = ".pdf")
  danfe_pdf(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"), arquivo)
  expect_identical(pdftools::pdf_info(arquivo)$pages, 1L)
  texto = gsub("\\s+", " ", pdftools::pdf_text(arquivo))
  expect_match(texto, "DANFE", fixed = TRUE)
  expect_match(texto, "3526 1011 2223 3300 0181 5500 1000 0010 0111 2345 6785", fixed = TRUE)
  expect_match(texto, "135260000012345", fixed = TRUE)
  expect_match(texto, "FOLHA 1/1", fixed = TRUE)
  expect_match(texto, "SEM VALOR FISCAL", fixed = TRUE)
  # O leiaute da NT 2026.010: o CRT, o tipo de regime de apuração reservado, os totais do IBS e da CBS e o total da
  # nota pelo vNFTot (116,10, com o IBS e a CBS; o vNF é 115,00).
  expect_match(texto, "C\u00d3DIGO DO REGIME TRIBUT\u00c1RIO 3 - REGIME NORMAL", fixed = TRUE)
  expect_match(texto, "TIPO DE REGIME DE APURA\u00c7\u00c3O DO IBS E DA CBS", fixed = TRUE)
  expect_match(texto, "TOTAL DO IBS / CBS / IS", fixed = TRUE)
  expect_match(texto, "OUTRAS DESPESAS ACESS\u00d3RIAS 0,00 116,10 TOTAL DO ICMS", fixed = TRUE)
  # O item: o código na descrição, o NCM e a classificação tributária, e as bases, as alíquotas e os valores de cada
  # tributo, na ordem do modelo (dois a dois: ICMS e CBS, IBS UF e IPI, IBS município e IS).
  expect_match(texto, "001 - \u00c1GUA MINERAL DE TESTE 500 ML", fixed = TRUE)
  expect_match(texto, "[NCM 22011000] [cClassTrib 000001]", fixed = TRUE)
  documento = xml2::read_xml(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"))
  # As medidas do texto num PDF que não é gravado (sem ele, o R abre o Rplots.pdf).
  grDevices::pdf(NULL)
  dados_da_nota = dados_do_danfe(documento, xml2::xml_find_first(documento, "//*[local-name()='infNFe']"))
  grDevices::dev.off()
  primeiro_item = dados_da_nota$itens_do_quadro[[1]]
  expect_identical(primeiro_item$bases$rotulo, c("ICMS", "IBS / CBS", "IPI"))
  expect_identical(primeiro_item$bases$valor, c("50,00", "50,00", "50,00"))
  expect_identical(primeiro_item$tributos$rotulo, c("ICMS", "CBS", "IBS UF", "IPI", "IBS MUN"))
  expect_identical(primeiro_item$tributos$aliquota, c("12,00%", "0,90%", "0,10%", "10,00%", "0,00%"))
  expect_identical(primeiro_item$tributos$valor, c("6,00", "0,45", "0,05", "5,00", "0,00"))
  expect_identical(primeiro_item$posicoes_dos_tributos$linha, c(1, 1, 2, 2, 3))
  expect_identical(primeiro_item$posicoes_dos_tributos$metade, c(0, 1, 0, 1, 0))
  expect_identical(primeiro_item$cst_cfop$valor, c("000", "6102"))
  # O DANFE NFC-e e o Simplificado seguem com os itens em tabela.
  expect_identical(dados_da_nota$itens$codigo, c("001", "002"))
  # Os campos condicionais que a nota não traz não aparecem (o item 4.6).
  expect_false(grepl("FCP", texto, fixed = TRUE))
  expect_false(grepl("MONOF\u00c1SIC", texto, fixed = TRUE))
  expect_false(grepl("ISSQN", texto, fixed = TRUE))
  expect_false(grepl("QR CODE", texto, fixed = TRUE))
  # Setenta itens: as folhas adicionais, cada uma com o cabeçalho e o número certo.
  nota = paste(readLines(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"), encoding = "UTF-8"), collapse = "\n")
  item = regmatches(nota, regexpr("(?s)<det nItem=\"1\">.*?</det>", nota, perl = TRUE))
  itens = character()
  for (numero in 1:70) {
    itens = c(itens, sub('nItem="1"', paste0('nItem="', numero, '"'), item, fixed = TRUE))
  }
  longa = sub("(?s)<det nItem=\"1\">.*</det>", paste(itens, collapse = ""), nota, perl = TRUE)
  arquivo_longo = tempfile(fileext = ".pdf")
  danfe_pdf(longa, arquivo_longo)
  paginas = pdftools::pdf_text(arquivo_longo)
  expect_gt(length(paginas), 2)
  for (numero in seq_along(paginas)) {
    expect_match(paginas[numero], sprintf("FOLHA %d/%d", numero, length(paginas)), fixed = TRUE)
    expect_match(paginas[numero], "DESCRI\u00c7\u00c3O DO PRODUTO", fixed = TRUE)
  }
  # Nenhum item se perde nem se repete entre as folhas.
  expect_identical(sum(lengths(regmatches(paginas, gregexpr("[NCM 22011000]", paginas, fixed = TRUE)))), 70L)
  expect_error(danfe_pdf(system.file("exemplos", "nfce_ce_contingencia.xml", package = "RNFe"), tempfile(fileext = ".pdf")),
               "danfce_pdf")
  expect_error(danfe_pdf(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"), "sem_extensao"), "\\.pdf")
})

test_that("o DANFE da NT 2026.010: a al\u00edquota efetiva, o IS por unidade, o monof\u00e1sico, o FCP e o QR Code", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  nota = paste(readLines(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"), encoding = "UTF-8"), collapse = "\n")
  # O primeiro item com redução da CBS (o gRed) e o Imposto Seletivo com a alíquota específica (adRemIS).
  nota = sub("<pCBS>0.90</pCBS>", "<pCBS>0.90</pCBS><gRed><pRedAliq>60.00</pRedAliq><pAliqEfet>0.36</pAliqEfet></gRed>", nota,
             fixed = TRUE)
  nota = sub("</IBSCBS>", paste0("</IBSCBS><IS><CSTIS>000</CSTIS><cClassTribIS>000001</cClassTribIS><vBCIS>50.00</vBCIS>",
                                 "<pIS>2.0000</pIS><adRemIS>1.5000</adRemIS><uTrib>LT</uTrib><qTrib>5.0000</qTrib>",
                                 "<vIS>1.00</vIS></IS>"), nota, fixed = TRUE)
  # O segundo item monofásico (ad rem), com o gMono nos totais; o FCP no total; o QR Code; sem o vNFTot.
  monofasico_ad_rem = paste0("<gIBSCBSMono><gIBSMonoAdRem><gMonoPadrao><qBCMono>24.0000</qBCMono><adRemIBS>0.1000</adRemIBS>",
                             "<vIBSMono>2.40</vIBSMono></gMonoPadrao></gIBSMonoAdRem><gCBSMonoAdRem><gMonoPadrao>",
                             "<qBCMono>24.0000</qBCMono><adRemCBS>0.2000</adRemCBS><vCBSMono>4.80</vCBSMono></gMonoPadrao>",
                             "</gCBSMonoAdRem><vTotIBSMonoItem>2.40</vTotIBSMonoItem><vTotCBSMonoItem>4.80</vTotCBSMonoItem>",
                             "</gIBSCBSMono>")
  nota = trocar_o_gibscbs_do_item(nota, 2, monofasico_ad_rem)
  nota = sub("</IBSCBSTot>", paste0("<gMono><vIBSMono>2.40</vIBSMono><vCBSMono>4.80</vCBSMono><vIBSMonoReten>0.00",
                                    "</vIBSMonoReten><vCBSMonoReten>0.00</vCBSMonoReten><vIBSMonoRet>0.00</vIBSMonoRet>",
                                    "<vCBSMonoRet>0.00</vCBSMonoRet></gMono></IBSCBSTot>"), nota, fixed = TRUE)
  nota = sub("<vFCP>0.00</vFCP>", "<vFCP>1.50</vFCP>", nota, fixed = TRUE)
  nota = sub("(?s)<vNFTot>.*?</vNFTot>", "", nota, perl = TRUE)
  nota = sub("</NFe>", "<infNFeSupl><qrCode>https://www.exemplo.gov.br/qrcode?p=123</qrCode></infNFeSupl></NFe>", nota,
             fixed = TRUE)
  arquivo = tempfile(fileext = ".pdf")
  danfe_pdf(nota, arquivo)
  texto_do_danfe = gsub("\\s+", " ", pdftools::pdf_text(arquivo))
  # A alíquota efetiva da CBS no lugar da cheia; o IS com a quantidade e a alíquota por unidade, sem o "%".
  expect_match(texto_do_danfe, "0,36%", fixed = TRUE)
  expect_false(grepl("0,90%", texto_do_danfe, fixed = TRUE))
  expect_match(texto_do_danfe, "IS QTD. 5,00 LT", fixed = TRUE)
  expect_match(texto_do_danfe, "IS ESP. 1,50/LT", fixed = TRUE)
  # O monofásico ad rem: a base em quantidade, as alíquotas por unidade e os valores, cada tributo na linha inteira das
  # duas colunas; a linha dele nos totais.
  expect_match(texto_do_danfe, "IBS / CBS MONO 24,00", fixed = TRUE)
  expect_match(texto_do_danfe, "CBS MONO 0,20 CBS MONO 4,80", fixed = TRUE)
  expect_match(texto_do_danfe, "IBS MONO 0,10 IBS MONO 2,40", fixed = TRUE)
  expect_match(texto_do_danfe, "VALOR DO IBS MONOF\u00c1SICO", fixed = TRUE)
  expect_match(texto_do_danfe, "VALOR DO FCP", fixed = TRUE)
  expect_match(texto_do_danfe, "QR CODE", fixed = TRUE)
  expect_length(palavras_sobrepostas_no_pdf(arquivo), 0)
  # Sem o vNFTot, o total da nota é o vNF.
  expect_match(texto_do_danfe, "OUTRAS DESPESAS ACESS\u00d3RIAS 0,00 115,00 TOTAL DO ICMS", fixed = TRUE)
})

test_that("o DANFE do monof\u00e1sico ad valorem: os r\u00f3tulos longos e os valores grandes sem cobrir um ao outro", {
  skip_if_not_installed("pdftools")
  nota = paste(readLines(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"), encoding = "UTF-8"), collapse = "\n")
  monofasico_ad_valorem = paste0(
    "<gIBSCBSMono><gIBSMonoAdValorem><gMonoPadrao><vBCMono>12345678.90</vBCMono><pAliqMonoUF>0.1000</pAliqMonoUF>",
    "<vIBSMonoUF>12345.67</vIBSMonoUF><pAliqMonoMun>0.0000</pAliqMonoMun><vIBSMonoMun>0.00</vIBSMonoMun>",
    "<vIBSMono>12345.67</vIBSMono></gMonoPadrao>",
    "<gMonoReten><vBCMonoReten>12345678.90</vBCMonoReten><pAliqMonoReten>0.1000</pAliqMonoReten>",
    "<vIBSMonoReten>12345678.90</vIBSMonoReten></gMonoReten></gIBSMonoAdValorem>",
    "<gCBSMonoAdValorem><gMonoPadrao><vBCMono>12345678.90</vBCMono><pAliqMonoCBS>0.9000</pAliqMonoCBS>",
    "<vCBSMono>111111.11</vCBSMono></gMonoPadrao><gMonoReten><vBCMonoReten>12345678.90</vBCMonoReten>",
    "<pAliqMonoReten>0.9000</pAliqMonoReten><vCBSMonoReten>12345678.90</vCBSMonoReten></gMonoReten></gCBSMonoAdValorem>",
    "<vTotIBSMonoItem>12345.67</vTotIBSMonoItem><vTotCBSMonoItem>111111.11</vTotCBSMonoItem></gIBSCBSMono>")
  nota = trocar_o_gibscbs_do_item(nota, 1, monofasico_ad_valorem)
  expect_length(erros_do_schema_da_nfe(nota), 0)
  arquivo = danfe_pdf(nota, tempfile(fileext = ".pdf"))
  texto_do_danfe = gsub("\\s+", " ", pdftools::pdf_text(arquivo))
  expect_match(texto_do_danfe, "CBS MONO RET.", fixed = TRUE)
  expect_match(texto_do_danfe, "12.345.678,90", fixed = TRUE)
  # Os tributos da monofasia, um por linha, nas colunas inteiras (metade NA), depois do ICMS e do IPI, dois a dois.
  documento = xml2::read_xml(nota)
  grDevices::pdf(NULL)
  primeiro_item = dados_do_danfe(documento, xml2::xml_find_first(documento, "//*[local-name()='infNFe']"))$itens_do_quadro[[1]]
  grDevices::dev.off()
  expect_identical(primeiro_item$tributos$rotulo,
                   c("ICMS", "IPI", "CBS MONO", "IBS UF MONO", "IBS MUN MONO", "CBS MONO RET.", "IBS MONO RET."))
  expect_identical(primeiro_item$posicoes_dos_tributos$linha, c(1, 1, 2, 3, 4, 5, 6))
  expect_identical(primeiro_item$posicoes_dos_tributos$metade, c(0, 1, NA, NA, NA, NA, NA))
  expect_length(palavras_sobrepostas_no_pdf(arquivo), 0)
})

test_that("a pagina\u00e7\u00e3o do DANFE: o item que n\u00e3o cabe no fim da primeira folha vai inteiro para a seguinte", {
  documento = xml2::read_xml(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"))
  grDevices::pdf(NULL)
  dados_da_nota = dados_do_danfe(documento, xml2::xml_find_first(documento, "//*[local-name()='infNFe']"))
  # A fatura, o FCP, o ICMS monofásico, a monofasia do IBS e da CBS e o ISSQN: os quadros que só aparecem quando a
  # nota os tem deixam lugar para uma ou duas linhas dos produtos na primeira folha, menos que as do primeiro item.
  dados_da_nota$fatura = "FAT-1"
  dados_da_nota$valor_fcp = "1.50"
  dados_da_nota$valor_icms_monofasico = "1.00"
  dados_da_nota$tem_grupo_monofasico = TRUE
  dados_da_nota$servicos = "10.00"
  geometria = geometria_da_primeira_folha(dados_da_nota)
  linhas_na_primeira = floor((geometria$altura_dos_produtos - 0.45) / ALTURA_DA_LINHA_DOS_PRODUTOS)
  linhas_dos_produtos = linhas_dos_produtos_do_danfe(dados_da_nota$itens_do_quadro)
  expect_gt(linhas_na_primeira, 0)
  expect_lt(linhas_na_primeira, sum(linhas_dos_produtos$item == 1))
  folhas = paginar_o_danfe(dados_da_nota)
  grDevices::dev.off()
  expect_identical(nrow(folhas[[1]]$linhas), 0L)
  expect_identical(folhas[[2]]$linhas$item, linhas_dos_produtos$item)
})

test_that("o DANFE da conting\u00eancia FS-DA, os volumes somados, a fatura inteira, a unidade tribut\u00e1vel e o FCP", {
  skip_if_not_installed("pdftools")
  nota = paste(readLines(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"), encoding = "UTF-8"), collapse = "\n")
  nota = sub("(?s)<protNFe.*</protNFe>", "", nota, perl = TRUE)
  nota = sub("<tpEmis>1</tpEmis>", "<tpEmis>5</tpEmis>", nota, fixed = TRUE)
  nota = sub("</vol>", "</vol><vol><qVol>10</qVol><esp>PALETE</esp><pesoL>800.000</pesoL><pesoB>900.000</pesoB></vol>", nota,
             fixed = TRUE)
  duplicatas = paste0("<dup><nDup>", sprintf("%03d", 1:30), "</nDup><dVenc>2026-11-15</dVenc><vDup>1234.56</vDup></dup>",
                      collapse = "")
  nota = sub("(?s)<cobr>.*</cobr>", paste0("<cobr><fat><nFat>FAT-1</nFat><vOrig>37036.80</vOrig><vDesc>0.00</vDesc>",
                                           "<vLiq>37036.80</vLiq></fat>", duplicatas, "</cobr>"), nota, perl = TRUE)
  nota = sub("<uTrib>UN</uTrib>", "<uTrib>CX</uTrib>", nota, fixed = TRUE)
  nota = sub("<vUnTrib>5.0000000000</vUnTrib>", "<vUnTrib>60.0000000000</vUnTrib>", nota, fixed = TRUE)
  arquivo = tempfile(fileext = ".pdf")
  danfe_pdf(nota, arquivo)
  texto = gsub("\\s+", " ", gsub("\u00ad", "-", pdftools::pdf_text(arquivo), fixed = TRUE))
  # O campo 2 com o código "Dados da NF-e" em blocos (o item 3.9.2): a UF, a forma, o CNPJ, o valor, o ICMS e o dia.
  expect_match(texto, "DADOS DA NF-E", fixed = TRUE)
  expect_match(texto, "3351 1444 7770 0016 1000 0000 0011 5001 2158", fixed = TRUE)
  expect_match(texto, "EMITIDA EM CONTING\u00caNCIA (FS-DA)", fixed = TRUE)
  expect_match(texto, "CAIXA / PALETE", fixed = TRUE)
  expect_match(texto, "1.020,500", fixed = TRUE)
  expect_match(texto, "VALOR L\u00cdQUIDO 37.036,80", fixed = TRUE)
  expect_match(texto, "030 15/11/2026 1.234,56", fixed = TRUE)
  expect_match(texto, "Unid. trib.: CX", fixed = TRUE)
  # O comércio exterior: a UF 99 e o documento com zeros; o dígito, calculado à parte (módulo 11, pesos 2 a 9).
  exterior = list(destinatario_uf_do_endereco = "EX", destinatario_documento = "AB123", valor_nota = "10.00",
                  valor_icms = "0.00", valor_st = NA, emissao = "2026-10-15T10:00:00-03:00", tipo_emissao = "2")
  expect_identical(dados_da_nfe_em_contingencia(exterior), "992000000000000000000000000100022153")
})
