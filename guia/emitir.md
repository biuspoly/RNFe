# Assinar, enviar e registrar eventos

[Voltar ao início](../README.md)

```r
nota = nfe_montar(lista_com_os_campos)                      # a NF-e a partir dos dados (veja "Montar os documentos")
assinada = xml_assinar(nota, "empresa.pfx", senha)          # ou o caminho de um arquivo: NF-e, NFC-e, CT-e, MDF-e, DPS ou evento
resposta = sefaz_autorizar(assinada, "empresa.pfx", senha)  # a situação (100), o protocolo e o nfeProc
writeLines(resposta$xml_autorizado, "nota_autorizada.xml", useBytes = TRUE)

sefaz_carta_correcao(resposta$chave, "ONDE SE LE RUA 10, LEIA-SE RUA 100", 1, "empresa.pfx", senha)
sefaz_cancelar(resposta$chave, resposta$protocolo, "PEDIDO CANCELADO PELO CLIENTE", "empresa.pfx", senha)
sefaz_inutilizar(cnpj, "CE", serie = 1, numero_inicial = 120, numero_final = 122,
                 justificativa = "NUMERACAO PULADA NA EMISSAO", certificado = "empresa.pfx", senha = senha)

# Em produção (por enquanto, só a NF-e): o ambiente no argumento e o tpAmb 1 na nota, os dois juntos.
nota = nfe_montar(lista_com_os_campos, ambiente = "producao")   # o tpAmb que falta sai 1
resposta = sefaz_autorizar(xml_assinar(nota, "empresa.pfx", senha), "empresa.pfx", senha, ambiente = "producao")
sefaz_cancelar(resposta$chave, resposta$protocolo, "NOTA EMITIDA EM DUPLICIDADE", "empresa.pfx", senha,
               ambiente = "producao")

sefaz_manifestar(chave_recebida, "ciencia", certificado = "empresa.pfx", senha = senha)   # o destinatário
sefaz_manifestar(chave_recebida, "confirmacao", certificado = "empresa.pfx", senha = senha,
                 sequencia = 2)                                    # a segunda confirmação (a primeira foi a 1)
sefaz_comprovante_entrega(resposta$chave, Sys.time(), "123456789", "MARIA DA SILVA", "assinatura.png",
                          "empresa.pfx", senha)                    # a entrega sem CT-e (o hash da imagem)
sefaz_insucesso_entrega(resposta$chave, Sys.time(), "recusa", "foto.jpg", "empresa.pfx", senha)   # na SVRS
sefaz_ator_interessado(resposta$chave, cnpj_do_transportador, "empresa.pfx", senha)   # o transportador baixa o XML
sefaz_epec("nota_em_contingencia.xml", "empresa.pfx", senha)   # a NF-e com tpEmis 4, quando a SEFAZ não responde
sefaz_cte_desacordo(chave_do_cte, "FRETE COBRADO EM DUPLICIDADE", "empresa.pfx", senha)   # o tomador do CT-e

cte = sefaz_cte_autorizar(xml_assinar(cte_montar(lista_do_cte), "empresa.pfx", senha), "empresa.pfx", senha)
sefaz_cte_cancelar(cte$chave, cte$protocolo, "FRETE EMITIDO PARA O TOMADOR ERRADO", "empresa.pfx", senha)
nfse_situacao_da_dps("DPS355030821122233300018100001000000000000123", "empresa.pfx", senha)   # a DPS já virou nota?

mdfe = sefaz_mdfe_autorizar(xml_assinar("mdfe.xml", "empresa.pfx", senha), "empresa.pfx", senha)   # o MDF-e
sefaz_mdfe_incluir_condutor(mdfe$chave, "NOME DO MOTORISTA", cpf_do_motorista, certificado = "empresa.pfx", senha = senha)
sefaz_mdfe_incluir_dfe(mdfe$chave, mdfe$protocolo, "2611606", "Recife", chaves_das_nfe, "2611606", "Recife",
                       certificado = "empresa.pfx", senha = senha)   # as NF-e do MDF-e com carregamento posterior
sefaz_mdfe_encerrar(mdfe$chave, mdfe$protocolo, "PE", "2611606", Sys.Date(), "empresa.pfx", senha)
sefaz_mdfe_cancelar(mdfe$chave, mdfe$protocolo, "VIAGEM DESISTIDA ANTES DA SAIDA", "empresa.pfx", senha)   # ou cancelar

nfse = nfse_emitir("dps.xml", "empresa.pfx", senha)          # a NFS-e Nacional gerada a partir da DPS
nfse_cancelar(nfse$chave, "erro_na_emissao", "VALOR DO SERVICO INFORMADO ERRADO", "empresa.pfx", senha)

nfce = nfce_qrcode("nfce.xml", endereco_qrcode_da_uf, endereco_consulta_da_uf)   # o QR-Code da NFC-e (versão 3)
nfce = nfce_qrcode("nfce.xml", endereco_qrcode_da_uf, endereco_consulta_da_uf, "empresa.pfx", senha)  # off-line
```

A nota pode vir de um arquivo ou do [`nfe_montar()`](montar.md), que monta o XML a partir de uma lista com os
campos, pelo schema oficial. A assinatura segue o Manual de Orientação: o elemento que tem o `Id` (`infNFe`, `infCte`, `infMDFe`, `infDPS`,
`infEvento`) é canonicalizado (C14N), o resumo SHA-1 dele vai na assinatura e o `SignedInfo` é assinado com a chave
do certificado (RSA); a DPS da NFS-e Nacional usa o SHA-256. A canonicalização é feita pelo RNFe e foi conferida com
1.000 NF-e reais autorizadas (o mesmo resumo e a assinatura verificada em todas) e com o PyNFe, que assina o mesmo XML
igual, byte a byte (ele tira os acentos antes; o RNFe não). O XML assinado vem sem os espaços entre as tags, que a
SEFAZ rejeita.

A autorização manda cada nota num lote só dela, no modo síncrono (a NT 2023.002 acaba com o assíncrono em 2027); se a
SEFAZ responde que vai processar depois (103), o RNFe consulta o recibo enquanto ele estiver em processamento (105). A
nota denegada também volta com o `nfeProc` (a SEFAZ guarda a nota com o protocolo da denegação). O autor do
cancelamento, da carta de correção e dos eventos do MDF-e é o emitente da chave, e o certificado pode ser o de outro
estabelecimento da empresa (o mesmo CNPJ-base): a nota de uma filial pode ser cancelada com o certificado da matriz. Na
manifestação e no desacordo do CT-e, o autor é o destinatário ou o tomador; quando é uma filial e o certificado é o da
matriz, ele vai em `destinatario` ou em `tomador`. A nota autorizada vem
com o `nfeProc` (a nota e o protocolo), que o `nfe_ler()` lê. Os eventos (cancelamento, carta de correção e
manifestação do destinatário, esta no Ambiente Nacional) são montados, assinados e enviados pelo RNFe, e voltam com o
`procEventoNFe`, que o `eventos_ler()` lê. O tomador do CT-e registra a prestação do serviço em desacordo (e cancela
o registro feito por engano) no autorizador do CT-e, com o `procEventoCTe` de volta.

Quando o envio da NF-e ou da NFC-e fica sem resposta (a conexão caiu, o tempo acabou, o recibo não trouxe o
resultado ou não foi achado, 106), a nota pode ter sido autorizada sem o emitente saber; mandada de novo, a SEFAZ
responde que já tem uma nota com o mesmo número (o modelo, a UF, o emitente, a série e o número formam a "chave
natural", item 2.2.7 do MOC 7.0): 204, duplicidade (regra 2B08-20 do Anexo I); 218, cancelada (2B08-30); 205,
denegada (2B08-40). Nos dois casos, o `sefaz_autorizar()` consulta a nota pela chave. Se a SEFAZ tem esta chave e o
`digVal` do protocolo (o campo PR10, que o MOC diz servir para "conferir a integridade da NFe original") é o resumo do
`infNFe` desta nota, calculado de novo e igual ao da assinatura, a nota autorizada é esta: o protocolo e o `nfeProc`
vêm da consulta, e a coluna `recuperada` fica `TRUE`. A nota recuperada que foi cancelada depois guarda o `nfeProc` da
autorização, com a situação de hoje (101, por exemplo). Se o `digVal` é outro, a chave foi autorizada com outro
conteúdo, e o XML que vale é o que foi enviado antes; o XML alterado depois de assinado também não é recuperado. Se a
SEFAZ tem o número com outra chave (539 no envio, regra 2B08-10, facultativa; 561, 562 e 613 na consulta, regras J05,
J04 e J06), o `problema` traz a outra chave quando a SEFAZ a manda. A 635 (2B08-50, facultativa: outra nota com o
mesmo número espera o processamento) pede para esperar e consultar. Se a SEFAZ não tem a chave (217, regra J03)
depois de um envio sem resposta, a nota pode ir de novo, mas só este mesmo XML, nunca outro número para a mesma
operação: ela pode estar sendo processada e sair autorizada logo depois, e então o novo envio volta 204 e o RNFe busca
o protocolo. A 204 seguida de 217 não combina (a consulta também procura pela chave natural), e o RNFe pede para
consultar de novo mais tarde. Conferido com respostas montadas na estrutura das da SVRS; a SEFAZ ainda não respondeu
um 204 de verdade ao RNFe.

O detalhe de cada evento da NF-e é montado pelo schema oficial dele, e a mensagem inteira, já assinada, é conferida no
schema geral dos eventos antes de ir à SEFAZ (os do CT-e e do MDF-e, nos schemas deles): o texto que o schema recusa
para com o nome do campo. Cada evento vai a quem o recebe, pelas notas técnicas: o cancelamento e a carta de correção,
ao autorizador da UF; a manifestação, o comprovante de entrega (NT 2021.001), o ator interessado (NT 2020.007) e o
EPEC (NT 2014.001), ao Ambiente Nacional; o insucesso na entrega (NT 2023.005), à SVRS. Cada manifestação conclusiva
(a confirmação, o desconhecimento, a operação não realizada) pode ser registrada até duas vezes na nota, a segunda
com a sequência 2, e vale a última: confirmar, desconhecer e confirmar de novo (NT 2020.001). No comprovante e no
insucesso de entrega, o RNFe calcula o hash da imagem como a NT pede (o SHA-1, em Base64, da chave seguida da imagem
em Base64); a imagem não vai à SEFAZ. O cancelamento de um deles leva a sequência do que é cancelado, e o seguinte, a
próxima sequência. O ator interessado autoriza um
transportador a baixar o XML da nota; o emitente ou o destinatário pode deixá-lo autorizar outros (o subcontratado,
o redespacho). O EPEC sai dos dados da própria nota emitida com `tpEmis` 4 (a chave, a data, a IE, o destinatário e os
totais), para bater com ela quando ela for autorizada: uma nota por vez, do mesmo ambiente (o `tpAmb`) e com o `cUF`
da chave. O PR e a PB não aceitam o EPEC desde 05/10/2026, e o EPEC bloqueado volta com as chaves pendentes. A
resposta de outro evento (outro tipo, outra sequência) não vale: vai para o `problema`.

O Ambiente Nacional e a SVRS levam uns minutos para saber um do outro: logo depois da autorização, o evento que vai ao
Ambiente Nacional (o comprovante de entrega, o ator interessado) pode voltar "Chave de acesso inexistente" (494); e a
nota do EPEC mandada logo depois dele, "NF-e com Tipo Emissão = 4, sem EPEC correspondente" (468). É esperar e mandar
de novo. Testado na homologação em 11/11/2026, com uma NF-e montada pelo `nfe_montar()`: o comprovante de entrega e o
cancelamento dele, o insucesso na entrega e o cancelamento dele e o cancelamento da nota foram registrados (135); o
EPEC foi registrado (136), e a nota dele, autorizada (100) depois de 5 minutos e cancelada (135). O ator interessado
pede um autorizado que seja emitente de CT-e (com um CNPJ que não é, volta 371): com uma transportadora de verdade, foi
registrado (135) em 16/11/2026.

O CT-e, o CT-e OS, a GTV-e e o CT-e simplificado vão compactados ao autorizador da UF, pelo serviço de cada um, e são
autorizados na hora; o QR-Code entra sozinho quando falta (na contingência off-line do CT-e, do CT-e OS e do
simplificado, com a chave assinada, o parâmetro `sign`; na GTV-e fora da emissão normal, cuja regra a NT não traz, o
QR-Code tem de vir pronto). O documento da SVC (`tpEmis` 7 ou 8) vai à SVC da UF, como a NF-e (veja abaixo). O emitente cancela o
CT-e e o CT-e OS com o `sefaz_cte_cancelar()` (o evento 110111, com o protocolo e a justificativa). Testado na SVRS de
homologação em 16/11/2026 com o certificado de uma transportadora: um CT-e dela, montado de novo pelo `cte_montar()`
como teste (com o IBS e a CBS, que a homologação já exige), foi autorizado (100) e cancelado (135). A consulta pela DPS
(`nfse_situacao_da_dps()`) diz se uma DPS já gerou a NFS-e, com a chave e o XML dela: serve quando a emissão ficou sem
resposta, antes de mandar a DPS de novo. Só o 404 diz que ela não gerou; o outro erro da Sefin (o limite de consultas,
a Sefin fora do ar) vai para o `problema`, e aí é consultar de novo antes de reenviar.

**A contingência pela SVC.** A NF-e e o CT-e montados com `contingencia = TRUE` (veja
[Montar os documentos](montar.md)) levam no `tpEmis` a SVC da UF, e a autorização os manda a ela: a NF-e, à SVC-AN ou à
SVC-RS; o CT-e, à SVC-SP ou à SVC-RS. A consulta e os eventos (o cancelamento, a carta de correção, o desacordo) do
documento da SVC também vão à SVC: logo depois da autorização, a SEFAZ da UF ainda não o conhece (o cancelamento
mandado a ela voltou 494, "Chave de Acesso inexistente"). O documento com a SVC que não é a da UF, e a NFC-e com o
`tpEmis` da SVC, nem são enviados. Testado na homologação em 23/11/2026: uma NF-e do RN foi autorizada pela SVC-AN
(100), consultada lá (100) e cancelada lá (135); um CT-e do MA, pela SVC-SP (100, 100 e 135). Um CT-e em contingência
off-line foi autorizado (100) pela SVRS, mas a consulta e o cancelamento dele voltaram 236 ("Tipo de emissão
inválido"): o serviço de consulta e de eventos da SVRS de homologação ainda não aceita a chave com o `tpEmis` 2.

O MDF-e vai compactado e é autorizado na hora pela SVRS, que atende todas as UF; o QR-Code dele entra sozinho
quando falta (no MDF-e em contingência, com a chave assinada pelo certificado, o parâmetro `sign`). Depois vêm a
inclusão de condutor e o encerramento (ou o cancelamento, o evento 110111), com o `procEventoMDFe` de volta. O MDF-e
foi autorizado (100) e cancelado (135) na SVRS de homologação em 23/11/2026.

**A inutilização de numeração** (NF-e e NFC-e) vai ao autorizador da UF do emitente com a faixa da série, o ano e a
justificativa; a homologada (102) volta com o `procInutNFe`, o pedido e o retorno, que se guarda como prova. O
certificado tem de ter o CNPJ-base do emitente. Desde 01/11/2026, o pedido não se aplica à NF-e do AC, da BA e de SP
(o § 6º da cláusula décima quarta do Ajuste SINIEF 7/05, pelo Ajuste SINIEF 40/26), e a função a recusa. O schema oficial em vigor só aceita números no `Id` do pedido: o CNPJ
alfanumérico ainda não tem como inutilizar. Testado na SVRS de homologação em 23/11/2026: inutilizada (102).
No MDF-e emitido com carregamento posterior (`indCarregaPosterior` 1: carga própria dentro da UF, quando o emitente,
no início da viagem, não tem acesso aos documentos fiscais transportados), as NF-e entram depois, pela inclusão de DF-e, com o município de carregamento e o de
descarregamento de cada nota; ele só se encerra depois de uma inclusão. Testado na SVRS de homologação em 10/11/2026:
o MDF-e com carregamento posterior foi autorizado (100), duas inclusões foram registradas (135; a segunda com a
sequência 2, embora o MOC diga que só vale a 1) e ele foi encerrado (135). A NFS-e Nacional é
gerada pela Sefin a partir da DPS que você monta pelo leiaute; o RNFe assina, compacta, envia e devolve a NFS-e (que o
`nfse_ler()` lê). O cancelamento também é montado e assinado aqui.

O QR-Code da NFC-e sai na versão 3 (NT 2025.001), que não usa mais o CSC: na emissão normal, a chave, a versão e o
ambiente; na contingência off-line, também o dia da emissão, o valor, o destinatário e a assinatura desses dados com o
mesmo certificado que assina a nota. Os endereços da consulta são os da UF do emitente, publicados no Portal da NFC-e,
e vão como argumento. O grupo sai no lugar certo para o schema, e a assinatura da nota não o cobre (pode ser antes ou
depois de `xml_assinar()`).

Testado na SVRS de homologação em 05/11/2026 com o certificado de uma empresa: uma NF-e montada a partir de uma nota
real, com o tpAmb 2, foi assinada pelo RNFe e autorizada (100); a carta de correção e o cancelamento foram registrados
(135) e a ciência da operação, no Ambiente Nacional (136). As rejeições que vieram antes foram de regras de negócio
da SEFAZ, que o schema não pega: o indicador do intermediador (434), o CPF do transportador zerado (543) e o
vencimento da parcela antes da emissão (900). O desacordo de um CT-e
inventado voltou "CT-e não consta na base de dados" (217): o evento passou pelo schema, pela assinatura e pelo órgão
de recepção. Um MDF-e de carga própria foi autorizado (100), ganhou um condutor e foi encerrado (135 nos dois). Na
Produção Restrita da NFS-e Nacional, uma NFS-e foi gerada (201) a partir de uma DPS montada sobre uma nota real e
cancelada (201), no leiaute da NT 009 que ela usava então (o XSD de 20/10/2026, com o `finNFSe` e outra ordem no
`cServ`); a série da DPS enviada por sistema próprio é outra que a do Emissor Nacional (a 70000 voltou E0010, a 1
passou). Depois a Produção Restrita passou para o leiaute 1.02 (o pacote de schemas de 08/12/2026, o mesmo do segundo
endereço da produção): a versão 1.02 na DPS e no pedido de cancelamento (o schema não aceita outra), o `indDest` no
`infDPS`, logo depois do `toma`, e obrigatório, os condomínios, o comércio exterior com a DUIMP e a DU-E no lugar da
DI e do RE. O `nfse_dps_montar()` e o `nfse_cancelar()` seguem esse leiaute; a DPS nele ainda não foi enviada à
Produção Restrita.

## Em produção

Por enquanto, só a NF-e (modelo 55) vai à produção: a autorização, a consulta, o cancelamento, a carta de correção, a
manifestação e os outros eventos dela, o cadastro de contribuintes e a Distribuição de DF-e da NF-e. A produção pede
duas coisas que têm de concordar: `ambiente = "producao"` no argumento e o `tpAmb` 1 na nota. Uma sem a outra é
recusada antes de qualquer conexão, e a nota de homologação nunca sai como de produção (nem o contrário). A NFC-e, o
CT-e, o MDF-e e a NFS-e Nacional seguem só na homologação (e na Produção Restrita), cada um até ser liberado. Os
endereços de produção vêm da Relação de Serviços Web de produção do Portal da NF-e
(`ferramentas/gerar_servicos_sefaz.R`).

Conferido em 01/12/2026: uma NF-e de verdade, de um emitente do CE (autorizador SVRS), foi autorizada em produção (100)
e cancelada no mesmo dia (135), pelo mesmo caminho que o RNFe faz: o endereço de produção da SVRS da Relação de
Serviços Web, o lote síncrono de uma nota e o evento 110111. O envio daquela nota foi feito por um sistema em Python
que conversa com a SEFAZ como o RNFe. Em 02/12/2026, o próprio RNFe consultou essa nota em produção
(`sefaz_situacao(..., ambiente = "producao")`, com o certificado do emitente): a SVRS respondeu a situação 101
("Cancelamento de NF-e homologado") e o evento 110111 registrado (135). O RNFe ainda não mandou uma nota de produção
ele mesmo. O envelope é o mesmo da homologação, conferida desde 05/11/2026: muda só o endereço e o `tpAmb`.

---

[Voltar ao início](../README.md)
