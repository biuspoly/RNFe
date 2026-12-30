# Os documentos auxiliares em PDF

[Voltar ao início](../README.md)

```r
danfe_pdf("nota_autorizada.xml", "danfe.pdf")        # A4, com quantas folhas os itens pedirem
danfe_simplificado_pdf("nota_autorizada.xml", "simplificado.pdf")                 # o DANFE Simplificado
danfe_simplificado_pdf("nota_autorizada.xml", "etiqueta.pdf", etiqueta = TRUE)    # a Etiqueta, sem os itens
danfce_pdf("nfce_autorizada.xml", "danfce.pdf")      # a bobina de 80 mm, com o QR-Code
dacte_pdf("cte_autorizado.xml", "dacte.pdf")         # o CT-e e o CT-e OS
damdfe_pdf("mdfe_autorizado.xml", "damdfe.pdf")      # o MDF-e (o modal rodoviário completo)
danfse_pdf("nfse.xml", "danfse.pdf")                 # o DANFSe v2.1 ou o Especial v1.0 da NFS-e Nacional
danfse_pdf("nfse.xml", "danfse.pdf", situacao = "cancelada")   # com a marca d'água (ou "substituida")
danfse_pdf("nfse.xml", "danfse.pdf", modelo = "padrao")        # o modelo escolhido ("padrao" ou "especial")
dacce_pdf("carta_de_correcao.xml", "carta.pdf")      # a carta de correção da NF-e ou do CT-e
```

Cada um segue o manual do documento: o DANFE, o Anexo II do Manual de Orientação da NF-e (as posições dos quadros e
o código de barras da chave em CODE-128C, conferido com o exemplo do manual, 09758364 com o dígito 48); com o CNPJ
alfanumérico, a chave vai em CODE-128 C e A, como manda a Nota Técnica Conjunta 2025.001. O DANFE segue o modelo
vertical da Nota Técnica 2026.010 v1.10 (o DANFE da Reforma Tributária): o código do regime tributário (CRT) no
cabeçalho, com o campo do tipo de regime de apuração do IBS e da CBS em branco (a NT o reserva), os totais dos produtos
e da nota, os do ICMS e do IPI e os do IBS, da CBS e do Imposto Seletivo, e, em cada item, o NCM e a classificação
tributária embaixo da descrição e as bases, as alíquotas e os valores do ICMS, do IBS, da CBS, do IPI e do IS. A
alíquota do IBS e da CBS é a efetiva quando há redução; o item monofásico mostra os campos da monofasia (na modalidade
ad rem, a base em quantidade e a alíquota por unidade, sem o "%"). As alíquotas e os valores vão dois a dois, como no
modelo (ICMS e CBS, IBS UF e IPI, IBS município e IS); os da monofasia, um por linha, com as colunas inteiras, porque o
nome deles com o valor não cabe em meia coluna. O item que não cabe no fim de uma folha vai inteiro para a seguinte. O FCP, o DIFAL, o ICMS e o IBS e a CBS monofásicos,
a fatura, o ISSQN e o QR Code só aparecem quando o XML os traz. O "VALOR TOTAL DA NOTA" é o `vNFTot` (com o IBS, a CBS
e o IS) quando a nota o tem, e o `vNF` quando não tem; as demais colunas mostram os valores do XML, como a NT permite
enquanto o preço com os tributos não tem campo próprio. O modelo da NT não tem a coluna do código do produto, que o
manual pede: ele vai no começo da descrição. O DANFE em paisagem não entrou. O DANFE Simplificado e a
Etiqueta seguem os campos mínimos dos itens 3.11 e 3.12 do mesmo anexo, que não traz leiaute: o desenho é o do RNFe,
em papel de 10 cm, para a chave com o CNPJ alfanumérico caber com o módulo mínimo do código de barras (0,02 cm). O
DANFE Simplificado Tipo 2 da NT 2026.002 não entrou: a nota técnica não traz o leiaute dele. O DANFE NFC-e segue o
Manual de Padrões Técnicos do DANFE NFC-e e QR Code (as divisões da bobina, a contingência e o consumidor); o DACTE, o
do CT-e 4.00 (também o DACTE OS); o DAMDFE, o Anexo II do Manual do MDF-e; e o DANFSe, a Nota Técnica SE/CGNFS-e
008/2026, versão 1.03.01, com os dois modelos dela. O Padrão (o DANFSe v2.1, Anexo I) tem os blocos do IBS e da CBS,
o do Simples Nacional e as linhas únicas de quando a nota não tem tomador, destinatário, intermediário ou ISSQN. O
Especial (o DANFSe Especial v1.0, Anexo II) é o dos novos fatos geradores do IBS e da CBS, os subitens 99.02 a 99.05 do
código de tributação nacional: o fornecedor e o adquirente sem a inscrição municipal, a operação no lugar do serviço,
os imóveis, os bens móveis e as operações de condomínio objeto da operação (até 5 imóveis, cobranças e descontos, e
até 10 bens, com "(...)" quando há mais), e nenhum bloco do ISSQN. O modelo sai pelo código da nota; `modelo` escolhe
um dos dois. Nos dois: a logomarca oficial da NFS-e no cabeçalho, a borda de 1 ponto e as linhas de meio ponto, as
datas e as horas como estão no XML, as reticências no texto que passa do tamanho da NT (77 caracteres no nome, 1.297
na descrição do serviço, 1.997 nas informações complementares, em que o texto do contribuinte é o que perde o fim
para as demais caberem), todos os itens do pedido, a marca d'água da nota cancelada ou substituída (o XML não diz
isso: a situação vai em `situacao`) e, com o PIS e a COFINS retidos, as contribuições retidas somando os dois e os de
apuração própria zerados. O total de ajustes do ISSQN soma o ajuste informado e o calculado (a fórmula corrigida na
versão 1.03.01); os ajustes da base do IBS e da CBS somam o desconto incondicionado, o ajuste calculado, o ISSQN (no
Especial, o ajuste da locação), o PIS, a COFINS e o ajuste do comércio exterior, e saem sem o sinal, como a NT manda.
A obra e o imóvel aparecem nas informações complementares campo a campo ("Inf. Obra - CIB:", "Inf. Imóvel - CEP:"), e
o prestador do Simples Nacional pode trazer a alíquota do Simples no lugar dos totais aproximados dos tributos. Os
campos do Simples Nacional que a versão 1.03 da NT acrescentou (o regime de apuração do IBS e da CBS, o código da
atividade, a receita bruta e a alíquota e o valor do IBS e da CBS no Simples) ainda não estão no leiaute 1.02 da
NFS-e: o RNFe os lê nos caminhos que a NT dá e, enquanto o leiaute não os traz, eles saem com o traço (o código da
atividade só aparece quando a nota o tem). Na nota do leiaute da NT SE/CGNFS-e 009, o destinatário vem do `infDPS` (o
leiaute 1.02, como no item 2.11) ou do `IBSCBS` (o schema de 20/10/2026, que a Produção Restrita usou antes da 1.02), e
a inscrição imobiliária vem de cada unidade do imóvel (todas, separadas por vírgula). A carta de
correção não tem modelo oficial: o desenho é o do RNFe, com a chave em código de barras, o registro na SEFAZ, a
correção e as condições de uso. Os documentos de homologação saem com a marca de sem valor fiscal (no DANFSe, "NFS-e
SEM VALIDADE JURÍDICA"). Na contingência, o DANFE com formulário de segurança leva o segundo código de barras "Dados da
NF-e", o do EPEC leva o protocolo do evento, e o DAMDFE leva as chaves dos documentos e o QR-Code assinado. Os códigos
de barras e os QR-Code dos exemplos foram lidos de volta por um leitor (o zxing), com a chave e o endereço certos. Tudo é desenhado com o `grid` do próprio R; o QR-Code precisa do pacote `qrcode`.

---

[Voltar ao início](../README.md)
