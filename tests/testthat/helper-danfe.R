# Troca o gIBSCBS do item (o primeiro, o segundo...) da nota pelo texto dado (o grupo da monofasia, nos testes).
trocar_o_gibscbs_do_item = function(nota, numero_do_item, texto_novo) {
  blocos_do_gibscbs = gregexpr("(?s)<gIBSCBS>.*?</gIBSCBS>", nota, perl = TRUE)[[1]]
  inicio_do_bloco = blocos_do_gibscbs[numero_do_item]
  fim_do_bloco = inicio_do_bloco + attr(blocos_do_gibscbs, "match.length")[numero_do_item] - 1
  paste0(substr(nota, 1, inicio_do_bloco - 1), texto_novo, substr(nota, fim_do_bloco + 1, nchar(nota)))
}

# As palavras da primeira folha que cobrem a seguinte na mesma linha (fora a marca d'água, de letra grande), em pares.
palavras_sobrepostas_no_pdf = function(arquivo) {
  palavras_da_folha = suppressMessages(pdftools::pdf_data(arquivo, font_info = TRUE)[[1]])
  palavras_da_folha = palavras_da_folha[palavras_da_folha$font_size < 20, ]
  palavras_da_folha = palavras_da_folha[order(palavras_da_folha$y, palavras_da_folha$x), ]
  sobrepostas = character()
  for (posicao in seq_len(nrow(palavras_da_folha) - 1)) {
    mesma_linha = palavras_da_folha$y[posicao + 1] == palavras_da_folha$y[posicao]
    fim_da_palavra = palavras_da_folha$x[posicao] + palavras_da_folha$width[posicao]
    if (mesma_linha && fim_da_palavra > palavras_da_folha$x[posicao + 1] + 0.5) {
      sobrepostas = c(sobrepostas, paste(palavras_da_folha$text[posicao], palavras_da_folha$text[posicao + 1]))
    }
  }
  sobrepostas
}
