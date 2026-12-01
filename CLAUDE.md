# RNFe

Pacote em R de documentos fiscais eletrônicos brasileiros (NF-e, NFC-e, CT-e, GTV-e, MDF-e, NFS-e): montar o XML
pelo schema, assinar, falar com a SEFAZ, ler o XML em tabelas e desenhar os PDFs. Projeto pessoal do Marlon (biuspoly),
parte do portfólio, irmão do `veiculosbr`. Só em R (decisão do usuário, 29/10/2026: no Python já existe o
PyNFe). O nome é **RNFe**, com o F maiúsculo como o PyNFe (era RNfe até 30/10/2026). Quem usa o pacote lê o README (curto: o que é, instalar, um exemplo e a lista das
páginas) e as páginas de `guia/`, uma por assunto; função nova entra na página do assunto dela.

## Testar

- Mudou documentação ou export: `roxygen2::roxygenise()` na raiz.
- `R CMD build .` e `R CMD check --as-cran --no-manual RNFe_*.tar.gz` (sem LaTeX nesta máquina), fora da
  pasta do pacote. O R fica em `C:\Program Files\R\R-4.6.1\bin`, fora do PATH; no PowerShell, `R` é o alias
  de `Invoke-History`: chamar `R.exe`/`Rscript.exe` pelo caminho inteiro e rodar R por arquivo `.R`.

## Regras

- **Responder em português (PT-BR).** Código, nomes de função e documentação também.
- **Escrever como o usuário escreve**: nomes descritivos, nada de `x`, `df`, `tmp`, `i`; `=` para atribuir,
  R base, passo a passo com `if`/`else`. Comentário só para o "porquê".
- **Nada da empresa entra aqui.** O usuário trabalha num grupo de revendas, e o código de lá (ERP, revendas,
  CNPJs, regras internas) não pode ser copiado nem traduzido linha a linha. Tudo é escrito do zero pela especificação pública
  (Manual de Orientação do Contribuinte, notas técnicas, schemas).
- **Dados de teste inventados.** CNPJ só os fictícios (11.222.333/0001-81, 11.444.777/0001-61) e o exemplo da
  Receita (12.ABC.345/01DE-35); CPF 123.456.789-09. Nota de teste é XML montado à mão, nunca uma nota real
  com os números trocados.
- **Toda regra diz de onde vem**: o manual ou a nota técnica, com a versão, no `@source` da função e na
  página do `guia/`. Exemplo de teste com resultado calculado à parte (pelo algoritmo do anexo da NT), não pelo próprio
  pacote.
- **Escopo do PyNFe e do nfelib** (decisão do usuário, 21/11/2026): montar, assinar, SEFAZ, ler, chave e os PDFs.
  Fica de fora o que nenhum dos dois tem: tabelas fiscais (CFOP, NCM, CST...), a descrição ao lado de cada código
  nos leitores (o código vem como está no XML), conferência por regra de negócio ou cálculo de imposto (IBS e CBS),
  SPED, consulta de CNPJ e OCR. O que saiu está na tag `antes-do-corte`. Tabela só a que o próprio pacote usa
  (endereços da SEFAZ, autorizadores e municípios), interna, sem função pública. O PDF guarda os textos que imprime
  no próprio arquivo, como o DACTE.
- **Lista pública enxuta**: peça interna fica interna.
- **CRAN:** strings do código R só em ASCII, com `\u00e3` no lugar do acento (comentário e roxygen podem ter
  acento). A ferramenta de escrita de arquivo transforma `\u00e3` na própria letra: depois de escrever um
  `.R`, converter de volta e conferir com `R CMD check` ("code files for non-ASCII characters").
- **Autor e mantenedor: Marlon Amaral <marlonsouzapro@outlook.com>.** Nunca deduzir nome de e-mail.
- **Sem emoji em arquivo-fonte**, nem em comentário.
- **Produção só nos documentos de `DOCUMENTOS_EM_PRODUCAO`** (`R/sefaz.R`; a NF-e desde 01/12/2026), e sempre com as
  duas coisas juntas: `ambiente = "producao"` e o `tpAmb` 1 no XML. Liberar outro documento = endereços de produção
  na `ferramentas/gerar_servicos_sefaz.R`, um documento de verdade autorizado e cancelado em produção, e o aviso #21.
