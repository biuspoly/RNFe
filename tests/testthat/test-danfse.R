texto_do_pdf = function(arquivo) {
  texto = paste(pdftools::pdf_text(arquivo), collapse = " ")
  gsub("\\s+", " ", gsub("\u00ad", "-", texto, fixed = TRUE))
}

# A marca d'água: o texto girado sai em pedaços; ficam os de letra grande, da esquerda para a direita.
marca_dagua_do_pdf = function(arquivo) {
  palavras = suppressMessages(pdftools::pdf_data(arquivo, font_info = TRUE)[[1]])
  da_marca = palavras[palavras$font_size > 50, ]
  paste(da_marca$text[order(da_marca$x)], collapse = "")
}

test_that("o DANFSe v2.1: uma folha, o QR-Code da consulta, os blocos e a marca da Produ\u00e7\u00e3o Restrita", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  arquivo = tempfile(fileext = ".pdf")
  expect_identical(danfse_pdf(system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe"), arquivo), arquivo)
  expect_identical(pdftools::pdf_info(arquivo)$pages, 1L)
  texto = texto_do_pdf(arquivo)
  expect_match(texto, "DANFSe v2.1", fixed = TRUE)
  expect_false(grepl("DANFSe Especial", texto, fixed = TRUE))
  expect_match(texto, "SEM VALIDADE JUR\u00cdDICA", fixed = TRUE)
  expect_match(texto, "35503082211222333000181000000000012326101234567898", fixed = TRUE)
  expect_match(texto, "11.222.333/0001-81", fixed = TRUE)
  expect_match(texto, "S\u00e3o Paulo / SP", fixed = TRUE)
  expect_match(texto, "R$ 1.010,00", fixed = TRUE)
  # Os ajustes da base do IBS e da CBS: o ISSQN, o PIS e a COFINS da nota (20 + 6,50 + 30).
  expect_match(texto, "Ajustes da Base de C\u00e1lculo Base de C\u00e1lculo Ap\u00f3s Ajustes", fixed = TRUE)
  expect_match(texto, "R$ 56,50", fixed = TRUE)
  # O indDest 0: o destinatário é o próprio tomador (a nota 3 da NT 008).
  expect_match(texto, "O DESTINAT\u00c1RIO \u00c9 O PR\u00d3PRIO TOMADOR/ADQUIRENTE DA OPERA\u00c7\u00c3O", fixed = TRUE)
  expect_match(texto, "Federais: 10,00%; Estaduais: 0,00%; Municipais: 2,00%", fixed = TRUE)
  # As máscaras da NT 008: o código de tributação (nn.nn.nn), o CEP (nn.nnn-nnn) e o município do cabeçalho.
  expect_match(texto, "01.05.01", fixed = TRUE)
  expect_match(texto, "3550308 / 01.001-000", fixed = TRUE)
  expect_match(texto, "Munic\u00edpio: S\u00e3o Paulo / SP", fixed = TRUE)
  expect_match(texto, "100301 / 3550308 / S\u00e3o Paulo / SP", fixed = TRUE)
})

test_that("o DANFSe: o benef\u00edcio municipal e as dedu\u00e7\u00f5es dos lugares da tabela da NT 008", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  nota = paste(readLines(system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe"), encoding = "UTF-8"), collapse = "\n")
  # O tpBM e o vCalcBM ficam nos valores da NFS-e (o infNFSe), não nos da DPS.
  nota = sub("<valores>\\s*<vBC>", "<valores><tpBM>2</tpBM><vCalcBM>100.00</vCalcBM><vBC>", nota, perl = TRUE)
  arquivo = tempfile(fileext = ".pdf")
  danfse_pdf(nota, arquivo)
  texto = texto_do_pdf(arquivo)
  expect_match(texto, "Redu\u00e7\u00e3o da BC em %", fixed = TRUE)
  expect_match(texto, "R$ 100,00", fixed = TRUE)
})

test_that("o DANFSe da nota no leiaute da NT 009: o destinat\u00e1rio, o CST e as dedu\u00e7\u00f5es somadas", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  arquivo = tempfile(fileext = ".pdf")
  danfse_pdf(nfse_no_leiaute_da_nt_009(), arquivo)
  texto = texto_do_pdf(arquivo)
  # O indDest 0: o destinatário é o próprio tomador.
  expect_match(texto, "O DESTINAT\u00c1RIO \u00c9 O PR\u00d3PRIO TOMADOR/ADQUIRENTE DA OPERA\u00c7\u00c3O", fixed = TRUE)
  expect_match(texto, "000 / 000001", fixed = TRUE)
  # O total de ajustes do ISSQN soma o vAjusteBCISSQN e o vCalcAjusteBCISSQN (100 + 100, a versão 1.03.01 da NT 008).
  expect_match(texto, "Total de Ajustes (Dedu\u00e7\u00f5es/Redu\u00e7\u00f5es)", fixed = TRUE)
  expect_match(texto, "R$ 200,00", fixed = TRUE)
  # O ajuste do comércio exterior entra na soma dos ajustes do IBS e da CBS, que sai sem o sinal: 20 + 6,50 + 30 - 100.
  com_comercio_exterior = trocar_uma_vez(nfse_no_leiaute_da_nt_009(), "<vAjusteBCISSQN>100.00</vAjusteBCISSQN>\n",
                                         paste0("<vAjusteBCISSQN>100.00</vAjusteBCISSQN>\n",
                                                "            <vAjusteBCIBSCBSComExt>-100.00</vAjusteBCIBSCBSComExt>\n"))
  expect_length(erros_no_schema_da_nfse(com_comercio_exterior), 0)
  texto_com_comercio_exterior = texto_do_pdf(danfse_pdf(com_comercio_exterior, tempfile(fileext = ".pdf")))
  expect_match(texto_com_comercio_exterior, "R$ 43,50 R$ 1.000,00", fixed = TRUE)
  expect_false(grepl("-43,50", texto_com_comercio_exterior, fixed = TRUE))
  # O destinatário que não é o tomador: com o grupo dest no infDPS (o 1.02) e no IBSCBS (o XSD de 20/10/2026).
  for (nota_com_destinatario in c(nfse_da_nt_009_com_destinatario(), nfse_do_xsd_de_20_10_com_destinatario_no_ibscbs())) {
    arquivo_com_destinatario = tempfile(fileext = ".pdf")
    danfse_pdf(nota_com_destinatario, arquivo_com_destinatario)
    texto_com_destinatario = texto_do_pdf(arquivo_com_destinatario)
    expect_match(texto_com_destinatario, "DESTINATARIO DE TESTE", fixed = TRUE)
    expect_match(texto_com_destinatario, "11.444.777/0001-61", fixed = TRUE)
    expect_false(grepl("DESTINAT\u00c1RIO DA OPERA\u00c7\u00c3O N\u00c3O IDENTIFICADO", texto_com_destinatario, fixed = TRUE))
  }
  # O CIB e a inscrição de cada unidade imobiliária do imóvel (o gUnidImob da NT 009), na ordem da NT 008 v1.03.
  arquivo_com_imoveis = tempfile(fileext = ".pdf")
  danfse_pdf(nfse_da_nt_009_com_imoveis(), arquivo_com_imoveis)
  expect_match(texto_do_pdf(arquivo_com_imoveis),
               "Inf. Im\u00f3vel - CIB: 12345678, 87654321 | Insc. Imob.: 0001112223, 0004445556 | N\u00fam. Ped.: PEDIDO-55", fixed = TRUE)
})

test_that("o DANFSe da NT 008 v1.03: a obra campo a campo e o xInfComp abreviado antes das outras informa\u00e7\u00f5es", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  com_obra = trocar_uma_vez(nfse_no_leiaute_da_nt_009(), "          <infoCompl>\n",
                            paste0("          <obra>\n            <inscImobFisc>0009998887</inscImobFisc>\n",
                                   "            <cObra>OBRA-1</cObra>\n          </obra>\n          <infoCompl>\n"))
  expect_length(erros_no_schema_da_nfse(com_obra), 0)
  texto_com_obra = texto_do_pdf(danfse_pdf(com_obra, tempfile(fileext = ".pdf")))
  expect_match(texto_com_obra, "Inf. Obra - C\u00f3d. Obra: OBRA-1 | Insc. Imob.: 0009998887 | N\u00fam. Ped.: PEDIDO-55", fixed = TRUE)
  # O xInfComp de 2000 caracteres: ele é que perde o fim, e o número do pedido, que vem depois, aparece inteiro.
  longa = trocar_uma_vez(nfse_no_leiaute_da_nt_009(), "<xInfComp>NFS-E DE TESTE DO PACOTE RNFE - SEM VALOR FISCAL</xInfComp>",
                         paste0("<xInfComp>", trimws(strrep("INFORMACAO ", 180)), "</xInfComp>"))
  texto_longo = texto_do_pdf(danfse_pdf(longa, tempfile(fileext = ".pdf")))
  expect_match(texto_longo, "... | N\u00fam. Ped.: PEDIDO-55 Totais Aproximados", fixed = TRUE)
})

test_that("o DANFSe Especial v1.0 da loca\u00e7\u00e3o de im\u00f3vel: os blocos do Anexo II e os registros at\u00e9 o m\u00e1ximo", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  nota = nfse_especial_de_locacao()
  expect_length(erros_no_schema_da_nfse(nota), 0)
  texto = texto_do_pdf(danfse_pdf(nota, tempfile(fileext = ".pdf")))
  expect_match(texto, "DANFSe Especial v1.0", fixed = TRUE)
  expect_match(texto, "Opera\u00e7\u00e3o N\u00e3o Sujeita ao ISSQN", fixed = TRUE)
  expect_false(grepl("Ambiente Gerador", texto, fixed = TRUE))
  expect_match(texto, "FORNECEDOR CNPJ / CPF / NIF Telefone", fixed = TRUE)
  expect_match(texto, "ADQUIRENTE CNPJ / CPF / NIF Telefone", fixed = TRUE)
  expect_false(grepl("Indicador Municipal", texto, fixed = TRUE))
  expect_false(grepl("TRIBUTA\u00c7\u00c3O MUNICIPAL", texto, fixed = TRUE))
  expect_match(texto, "OPERA\u00c7\u00c3O / FORNECIMENTO", fixed = TRUE)
  expect_match(texto, "99.03.01", fixed = TRUE)
  expect_match(texto, "Loca\u00e7\u00e3o de bens im\u00f3veis.", fixed = TRUE)
  expect_match(texto, "Descri\u00e7\u00e3o da Opera\u00e7\u00e3o", fixed = TRUE)
  expect_match(texto, "IM\u00d3VEIS OBJETO DA OPERA\u00c7\u00c3O", fixed = TRUE)
  expect_match(texto, "3550308 / S\u00e3o Paulo / SP 10/11/2026", fixed = TRUE)
  expect_match(texto, "50,00% R$ 2.000,00 R$ 100,00 R$ 50,00", fixed = TRUE)
  expect_match(texto, "RUA DO IMOVEL, 10, SALA 2, CENTRO, CEP 01.001-000", fixed = TRUE)
  # Cinco unidades, e o "(...)" (a nota 5 do item 3.4.1): a sexta e a sétima não aparecem.
  expect_match(texto, "10000005", fixed = TRUE)
  expect_false(grepl("10000006", texto, fixed = TRUE))
  expect_false(grepl("0000000006", texto, fixed = TRUE))
  expect_identical(lengths(regmatches(texto, gregexpr("(...)", texto, fixed = TRUE))), 2L)
  # Os ajustes do Especial: a locação no lugar do ISSQN (40 + 6,50 + 30).
  expect_match(texto, "R$ 76,50", fixed = TRUE)
  expect_match(texto, "VALOR DA OPER. / FORNECIMENTO", fixed = TRUE)
  expect_match(texto, "Total das Reten\u00e7\u00f5es Federais", fixed = TRUE)
  expect_false(grepl("ISSQN / Federais", texto, fixed = TRUE))
  # As informações complementares do Especial não têm as da obra, do imóvel nem as do município.
  expect_false(grepl("Insc. Imob.:", texto, fixed = TRUE))
  expect_match(texto, "Inf. Cont.: NFS-E DE TESTE DO PACOTE RNFE - SEM VALOR FISCAL | N\u00fam. Ped.: PEDIDO-55", fixed = TRUE)
})

test_that("o DANFSe Especial: os bens m\u00f3veis, os condom\u00ednios e o modelo escolhido", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  bens_moveis = nfse_especial_de_bens_moveis()
  expect_length(erros_no_schema_da_nfse(bens_moveis), 0)
  texto_dos_bens = texto_do_pdf(danfse_pdf(bens_moveis, tempfile(fileext = ".pdf")))
  expect_match(texto_dos_bens, "BENS M\u00d3VEIS OBJETO DA OPERA\u00c7\u00c3O", fixed = TRUE)
  expect_match(texto_dos_bens, "8471.00.10", fixed = TRUE)
  expect_match(texto_dos_bens, "BEM MOVEL DE TESTE 10", fixed = TRUE)
  # Dez bens, e o "(...)" (a nota 6 do item 3.4.1).
  expect_false(grepl("8471.00.11", texto_dos_bens, fixed = TRUE))
  expect_false(grepl("BEM MOVEL DE TESTE 11", texto_dos_bens, fixed = TRUE))
  expect_identical(lengths(regmatches(texto_dos_bens, gregexpr("(...)", texto_dos_bens, fixed = TRUE))), 3L)
  condominio = nfse_especial_de_condominio()
  expect_length(erros_no_schema_da_nfse(condominio), 0)
  texto_do_condominio = texto_do_pdf(danfse_pdf(condominio, tempfile(fileext = ".pdf")))
  expect_match(texto_do_condominio, "OPERA\u00c7\u00d5ES DE CONDOM\u00cdNIOS", fixed = TRUE)
  expect_match(texto_do_condominio, "05/11/2026", fixed = TRUE)
  expect_match(texto_do_condominio, "Condom\u00ednio Ordin\u00e1rio TAXA DO MES R$ 800,00", fixed = TRUE)
  expect_match(texto_do_condominio, "Fundo de Reserva - R$ 200,00", fixed = TRUE)
  expect_match(texto_do_condominio, "Desconto Condicionado PONTUALIDADE R$ 30,00", fixed = TRUE)
  # O modelo pode ser escolhido: o Padrão na nota do Especial, e o Especial na nota comum; outro é recusado.
  texto_no_padrao = texto_do_pdf(danfse_pdf(condominio, tempfile(fileext = ".pdf"), modelo = "padrao"))
  expect_match(texto_no_padrao, "DANFSe v2.1", fixed = TRUE)
  expect_false(grepl("CONDOM\u00cdNIOS", texto_no_padrao, fixed = TRUE))
  exemplo = system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe")
  expect_match(texto_do_pdf(danfse_pdf(exemplo, tempfile(fileext = ".pdf"), modelo = "especial")), "DANFSe Especial v1.0",
               fixed = TRUE)
  expect_error(danfse_pdf(exemplo, tempfile(fileext = ".pdf"), modelo = "simplificado"), "modelo")
})

test_that("o DANFSe do Simples Nacional: o bloco da v1.03, os campos que o leiaute 1.02 n\u00e3o tem e a al\u00edquota do Simples", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  # O não optante não tem o bloco (a nota 5 do item 2.4.5).
  exemplo = system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe")
  expect_false(grepl("SIMPLES NACIONAL", texto_do_pdf(danfse_pdf(exemplo, tempfile(fileext = ".pdf"))), fixed = TRUE))
  # No leiaute 1.02, o bloco com a receita bruta no traço e sem a segunda linha; a linha dos tributos traz a alíquota.
  simples = nfse_do_simples_nacional()
  expect_length(erros_no_schema_da_nfse(simples), 0)
  texto_do_simples = texto_do_pdf(danfse_pdf(simples, tempfile(fileext = ".pdf")))
  expect_match(texto_do_simples, "SIMPLES NACIONAL Receita Bruta no Simples Nacional -", fixed = TRUE)
  expect_false(grepl("IBS no Simples Nacional", texto_do_simples, fixed = TRUE))
  expect_match(texto_do_simples, "Al\u00edquota no Simples Nacional: 6,00%", fixed = TRUE)
  expect_false(grepl("Totais Aproximados", texto_do_simples, fixed = TRUE))
  expect_false(grepl("C\u00f3digo da Atividade do Simples Nacional", texto_do_simples, fixed = TRUE))
  # Com os campos da v1.03 nos caminhos da NT: o regime do IBS e da CBS, a atividade, a receita bruta e o gTribSN.
  texto_v103 = texto_do_pdf(danfse_pdf(nfse_do_simples_nacional_com_os_campos_da_v103(), tempfile(fileext = ".pdf")))
  expect_match(texto_v103, "Reg. Apur. Tribut\u00e1ria pelo SN para IBS/CBS", fixed = TRUE)
  expect_match(texto_v103, "C\u00f3digo da Atividade do Simples Nacional 123 Descri\u00e7\u00e3o do Servi\u00e7o", fixed = TRUE)
  expect_match(texto_v103, "R$ 360.000,00", fixed = TRUE)
  expect_match(texto_v103, "0,15% R$ 1,50 0,85% R$ 8,50", fixed = TRUE)
})

test_that("o DANFSe que n\u00e3o cabe: sem as linhas de endere\u00e7o e sem o canhoto, numa p\u00e1gina s\u00f3, com os totais", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  nota = nfse_especial_que_nao_cabe_inteira()
  expect_length(erros_no_schema_da_nfse(nota), 0)
  arquivo = danfse_pdf(nota, tempfile(fileext = ".pdf"))
  expect_identical(pdftools::pdf_info(arquivo)$pages, 1L)
  texto = texto_do_pdf(arquivo)
  expect_match(texto, "INTERMEDIARIO DE TESTE", fixed = TRUE)
  # A nota 1 do Anexo: a linha do endereço e do e-mail sai das quatro pessoas; o canhoto (opcional) sai também.
  expect_false(grepl("E-mail", texto, fixed = TRUE))
  expect_false(grepl("RUA DE TESTE", texto, fixed = TRUE))
  expect_false(grepl("IDENTIFICA\u00c7\u00c3O E ASSINATURA", texto, fixed = TRUE))
  # As informações complementares e a linha dos totais dos tributos ficam dentro da borda da página.
  expect_match(texto, "N\u00fam. Ped.: PEDIDO-55 Totais Aproximados", fixed = TRUE)
  palavras = pdftools::pdf_data(arquivo)[[1]]
  altura_em_pontos = pdftools::pdf_pagesize(arquivo)$height[1]
  linha_dos_totais = palavras[palavras$text == "Aproximados", ]
  expect_lt((linha_dos_totais$y + linha_dos_totais$height) / altura_em_pontos * 29.7, 29.55)
  # A nota que cabe continua com o endereço e o canhoto.
  texto_da_que_cabe = texto_do_pdf(danfse_pdf(nfse_especial_de_locacao(), tempfile(fileext = ".pdf")))
  expect_match(texto_da_que_cabe, "E-mail", fixed = TRUE)
  expect_match(texto_da_que_cabe, "IDENTIFICA\u00c7\u00c3O E ASSINATURA", fixed = TRUE)
})

test_that("o DANFSe Especial: a inscri\u00e7\u00e3o de cada unidade na linha dela e o im\u00f3vel do leiaute 1.01", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  # A primeira unidade sem inscrição: o traço fica na linha dela, e a inscrição da segunda, na linha do endereço.
  sem_inscricao = trocar_uma_vez(nfse_especial_de_locacao(), "<inscImobFisc>0000000001</inscImobFisc>\n", "")
  expect_length(erros_no_schema_da_nfse(sem_inscricao), 0)
  palavras = pdftools::pdf_data(danfse_pdf(sem_inscricao, tempfile(fileext = ".pdf")))[[1]]
  coluna_das_inscricoes = 15.62 / 2.54 * 72
  primeira_unidade = palavras[palavras$text == "10000001", ]
  traco_da_primeira = palavras[palavras$text == "-" & palavras$x > coluna_das_inscricoes & palavras$y == primeira_unidade$y, ]
  expect_identical(nrow(traco_da_primeira), 1L)
  segunda_unidade = palavras[palavras$text == "RUA" & palavras$y > primeira_unidade$y, ]
  inscricao_da_segunda = palavras[palavras$text == "0000000002", ]
  expect_identical(inscricao_da_segunda$y, segunda_unidade$y)
  # O leiaute 1.01: o imóvel é uma unidade só, com a inscrição e o endereço nele mesmo.
  exemplo = paste(readLines(system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe"), encoding = "UTF-8"), collapse = "\n")
  imovel_do_1_01 = trocar_uma_vez(exemplo, "          <indDest>0</indDest>\n",
                                  paste0("          <indDest>0</indDest>\n          <imovel>\n",
                                         "            <inscImobFisc>0007778889</inscImobFisc>\n            <end>\n",
                                         "              <CEP>01001000</CEP>\n              <xLgr>RUA DO IMOVEL</xLgr>\n",
                                         "              <nro>10</nro>\n              <xBairro>CENTRO</xBairro>\n",
                                         "            </end>\n          </imovel>\n"))
  # O imóvel não acrescenta erro no XSD 1.01 (o exemplo já tem um: o padrão da série no XSD oficial começa com "^").
  schema_do_1_01 = xml2::read_xml(system.file("schemas", "nfse", "NFSe_v1.01.xsd", package = "RNFe"))
  validacao_do_exemplo = xml2::xml_validate(xml2::read_xml(exemplo), schema_do_1_01)
  validacao_com_imovel = xml2::xml_validate(xml2::read_xml(imovel_do_1_01), schema_do_1_01)
  expect_identical(attr(validacao_com_imovel, "errors"), attr(validacao_do_exemplo, "errors"))
  texto_do_1_01 = texto_do_pdf(danfse_pdf(imovel_do_1_01, tempfile(fileext = ".pdf"), modelo = "especial"))
  expect_match(texto_do_1_01, "RUA DO IMOVEL, 10, CENTRO, CEP 01.001-000 0007778889", fixed = TRUE)
})

test_that("o DANFSe da NT 008 v1.02: as datas do XML, a marca d'\u00e1gua, o PIS e a COFINS retidos e os itens do pedido", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  exemplo = system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe")
  nota = paste(readLines(exemplo, encoding = "UTF-8"), collapse = "\n")
  texto = texto_do_pdf(danfse_pdf(exemplo, tempfile(fileext = ".pdf")))
  expect_match(texto, "20/10/2026 10:00:05", fixed = TRUE)
  expect_match(texto, "20/10/2026 10:00:00", fixed = TRUE)
  # A data e a hora como estão no XML (o campo representa o conteúdo da tag), mesmo noutro fuso: no horário de
  # Brasília, o processamento em UTC seria 19/10/2026 21:30:05.
  em_utc = sub("<dhProc>2026-10-20T10:00:05-03:00</dhProc>", "<dhProc>2026-10-20T00:30:05+00:00</dhProc>", nota,
               fixed = TRUE)
  texto_em_utc = texto_do_pdf(danfse_pdf(em_utc, tempfile(fileext = ".pdf")))
  expect_match(texto_em_utc, "20/10/2026 00:30:05", fixed = TRUE)
  expect_false(grepl("21:30:05", texto_em_utc, fixed = TRUE))
  # O PIS e a COFINS de apuração própria (tpRetPisCofins 2), e as retidas sem a CSLL: o traço.
  expect_match(texto, "Contribui\u00e7\u00f5es Sociais - Retidas R$ 15,00 - -", fixed = TRUE)
  expect_match(texto, "Descri\u00e7\u00e3o Contrib. Sociais - Retidas R$ 6,50 R$ 30,00", fixed = TRUE)
  expect_identical(marca_dagua_do_pdf(danfse_pdf(exemplo, tempfile(fileext = ".pdf"))), "")
  # A marca d'água da nota cancelada e da substituída; outra situação é recusada.
  expect_identical(marca_dagua_do_pdf(danfse_pdf(exemplo, tempfile(fileext = ".pdf"), situacao = "cancelada")),
                   "CANCELADA")
  expect_identical(marca_dagua_do_pdf(danfse_pdf(exemplo, tempfile(fileext = ".pdf"), situacao = "substituida")),
                   "SUBSTITU\u00cdDA")
  expect_error(danfse_pdf(exemplo, tempfile(fileext = ".pdf"), situacao = "anulada"), "situa\u00e7\u00e3o")
  # Retidos (tpRetPisCofins 1): as retidas somam o PIS e a COFINS (6,50 + 30,00), e os próprios saem zerados.
  retidos = sub("<tpRetPisCofins>2</tpRetPisCofins>", "<tpRetPisCofins>1</tpRetPisCofins>", nota, fixed = TRUE)
  texto_retidos = texto_do_pdf(danfse_pdf(retidos, tempfile(fileext = ".pdf")))
  expect_match(texto_retidos, "Contribui\u00e7\u00f5es Sociais - Retidas R$ 15,00 - R$ 36,50", fixed = TRUE)
  expect_match(texto_retidos, "Descri\u00e7\u00e3o Contrib. Sociais - Retidas R$ 0,00 R$ 0,00 PIS e COFINS retidos",
               fixed = TRUE)
  # Nos outros códigos, o valor informado (a NT diz "= 1" e "nos demais casos"); a descrição, no tamanho do campo (35).
  codigo_4 = sub("<tpRetPisCofins>2</tpRetPisCofins>", "<tpRetPisCofins>4</tpRetPisCofins>", nota, fixed = TRUE)
  descricao_do_4 = "PIS e COFINS retidos, CSLL n\u00e3o retida"
  expect_gt(nchar(descricao_do_4), 35)
  texto_do_4 = texto_do_pdf(danfse_pdf(codigo_4, tempfile(fileext = ".pdf")))
  expect_match(texto_do_4, paste("R$ 6,50 R$ 30,00", paste0(substr(descricao_do_4, 1, 32), "...")), fixed = TRUE)
  # Os itens do pedido (gItemPed): todos, separados por vírgula.
  com_itens = sub("</xPed>", "</xPed><gItemPed><xItemPed>10</xItemPed><xItemPed>20</xItemPed></gItemPed>", nota,
                  fixed = TRUE)
  expect_match(texto_do_pdf(danfse_pdf(com_itens, tempfile(fileext = ".pdf"))), "Item Ped.: 10, 20", fixed = TRUE)
})

test_that("o DANFSe: o texto que passa do tamanho da NT leva retic\u00eancias", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  expect_identical(conteudo_do_danfse(strrep("A", 80), 77), paste0(strrep("A", 77), "..."))
  expect_identical(conteudo_do_danfse(strrep("A", 77), 77), strrep("A", 77))
  # No campo que só traz o tamanho, o texto com as reticências cabe nele.
  expect_identical(conteudo_do_danfse(strrep("A", 40), tamanho = 35), paste0(strrep("A", 32), "..."))
  expect_identical(conteudo_do_danfse(strrep("A", 35), tamanho = 35), strrep("A", 35))
  expect_identical(conteudo_do_danfse(NA), "-")
  # A largura do texto se mede num dispositivo gráfico: um vazio, para não gravar o Rplots.pdf.
  grDevices::pdf(NULL)
  com_reticencias = tryCatch(linhas_com_reticencias(c("um", "dois", "tres"), 2, 20), finally = grDevices::dev.off())
  expect_identical(com_reticencias, c("um", "dois..."))
  expect_identical(linhas_com_reticencias(c("um", "dois"), 2, 20), c("um", "dois"))
  nota = paste(readLines(system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe"), encoding = "UTF-8"),
               collapse = "\n")
  # A descrição do serviço vai até 1297 caracteres (76 vezes a frase de 17, e o começo da seguinte; só pelas 12 linhas,
  # caberiam 96); o nome, até 77, com letras estreitas, que cabem no quadro.
  descricao_longa = trimws(strrep("SERVICO DE TESTE ", 100))
  longa = sub("LICENCA DE USO DE SOFTWARE DE TESTE", descricao_longa, nota, fixed = TRUE)
  longa = sub("<xNome>EMPRESA DE TESTE LTDA</xNome>", paste0("<xNome>", strrep("l", 90), "</xNome>"), longa, fixed = TRUE)
  texto = texto_do_pdf(danfse_pdf(longa, tempfile(fileext = ".pdf")))
  expect_match(texto, paste0(" ", strrep("l", 77), "... "), fixed = TRUE)
  expect_false(grepl(strrep("l", 78), texto, fixed = TRUE))
  expect_match(texto, "TESTE SERVI...", fixed = TRUE)
  vezes_da_descricao = lengths(regmatches(texto, gregexpr("SERVICO DE TESTE", texto, fixed = TRUE)))
  expect_identical(vezes_da_descricao, 76L)
})

test_that("a logomarca da NFS-e: no tamanho m\u00ednimo da NT, sem deformar, antes do quadro seguinte", {
  logomarca = readRDS(system.file("extdata", "logo_nfse.rds", package = "RNFe"))
  expect_s3_class(logomarca, "raster")
  # O quadro do Anexo I (4,00 cm por 0,85 cm) é o mínimo: na altura dele, a largura passa de 4,00 e acaba antes de 5,41.
  largura_na_altura_minima = 0.85 * ncol(logomarca) / nrow(logomarca)
  expect_gte(largura_na_altura_minima, 4.00)
  expect_lte(0.49 + largura_na_altura_minima, 5.41)
  expect_gte(nrow(logomarca), 100)
})

test_that("o DANFSe sem tomador e sem ISSQN: as linhas \u00fanicas da NT 008", {
  skip_if_not_installed("pdftools")
  skip_if_not_installed("qrcode")
  nota = paste(readLines(system.file("exemplos", "nfse_sp_v101.xml", package = "RNFe"), encoding = "UTF-8"), collapse = "\n")
  nota = sub("(?s)<toma>.*</toma>", "", nota, perl = TRUE)
  nota = sub("<tribISSQN>1</tribISSQN>", "<tribISSQN>4</tribISSQN>", nota, fixed = TRUE)
  arquivo = tempfile(fileext = ".pdf")
  danfse_pdf(nota, arquivo)
  texto = texto_do_pdf(arquivo)
  expect_match(texto, "TOMADOR/ADQUIRENTE DA OPERA\u00c7\u00c3O N\u00c3O IDENTIFICADO NA NFS", fixed = TRUE)
  expect_match(texto, "OPERA\u00c7\u00c3O N\u00c3O SUJEITA AO ISSQN", fixed = TRUE)
  # A nota do MEI, sem o IBS e a CBS: os campos sem valor levam o traço.
  arquivo_mei = tempfile(fileext = ".pdf")
  danfse_pdf(system.file("exemplos", "nfse_ce_mei_v100.xml", package = "RNFe"), arquivo_mei)
  texto_mei = texto_do_pdf(arquivo_mei)
  expect_match(texto_mei, "Federais: -; Estaduais: -; Municipais: -", fixed = TRUE)
  # Sem o grupo do IBS e da CBS, o leiaute não diz o destinatário.
  expect_match(texto_mei, "DESTINAT\u00c1RIO DA OPERA\u00c7\u00c3O N\u00c3O IDENTIFICADO NA NFS", fixed = TRUE)
  expect_error(danfse_pdf(system.file("exemplos", "nfe_proc_sp.xml", package = "RNFe"), tempfile(fileext = ".pdf")),
               "NFS-e Nacional")
})
