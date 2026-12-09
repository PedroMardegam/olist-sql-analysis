# Olist SQL Analysis 

Análise de e-commerce em T-SQL (SQL Server) com dados reais de um marketplace brasileiro.

Montei este projeto para treinar SQL em cima de um modelo relacional de verdade, com várias tabelas, dados imperfeitos e perguntas de negócio para responder. Estou vindo de suporte técnico e de Engenharia de Software, e quero fazer a transição para a área de dados, então este repositório é também o registro de como eu aprendo.

## O que eu quero descobrir

1. Quais categorias de produto trazem mais receita?
2. Em quais estados as entregas mais atrasam?
3. Atraso na entrega derruba a nota que o cliente dá?
4. Quais vendedores concentram a maior parte das vendas?

## Principais achados

1. **Receita:** `health_beauty` lidera (9,3% da receita), mas receita e volume divergem: o ticket médio é de R$ 57 em `electronics` e de R$ 1.099 em `computers`.
2. **Atraso por estado:** a taxa nacional é de 6,77%. Os 9 estados do Nordeste ficam acima da média, com `AL` em 21,4%, e `SP` e `RJ` respondem por metade dos atrasos pelo volume de pedidos.
3. **Atraso e nota:** pedidos atrasados têm nota média de 2,27 contra 4,29 no prazo, e 1 a 3 dias de atraso já tiram 1 ponto.
4. **Vendedores:** 127 vendedores (4,3%) geram metade da receita, e o maior responde por apenas 1,7%.

## De onde vêm os dados

Usei o [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce), do Kaggle: cerca de 100 mil pedidos feitos entre 2016 e 2018, todos anonimizados. São 9 tabelas que se relacionam entre si, então quase toda pergunta exige juntar mais de uma. Os dados não estão neste repositório: baixe-os na página do dataset, onde também está a licença de uso.

| Tabela | O que guarda | Linhas |
|---|---|---|
| orders | Pedidos e datas de cada etapa | 99.441 |
| order_items | Itens de cada pedido, preço e frete | 112.650 |
| order_payments | Forma e valor do pagamento | 103.886 |
| order_reviews | Notas e comentários | 99.224 |
| customers | Cidade e estado do cliente | 99.441 |
| sellers | Cidade e estado do vendedor | 3.095 |
| products | Categoria, peso e dimensões | 32.951 |
| product_category_name_translation | Tradução das categorias (PT para EN) | 71 |
| geolocation | Coordenadas por prefixo de CEP | [preencher] |

## Modelo de dados

![Diagrama do modelo](diagrama_olist.png)

`orders` é a tabela central: liga clientes, itens, pagamentos e avaliações. `order_items` conecta pedidos a produtos e vendedores. `geolocation` e `product_category_name_translation` ficam sem chave estrangeira: a primeira tem vários registros por CEP, e a segunda não cobre todas as categorias de `products`.

Os nomes `product_name_lenght` e `product_description_lenght` estão com a grafia errada no dataset original, e mantive como vieram.

## Ferramentas

SQL Server (edição Developer), SSMS e T-SQL.

## Estrutura do repositório

```
├── README.md
├── diagrama_olist.png
├── .gitignore
├── scripts/
│   ├── 00_validacao_importacao.sql   conferências da importação
│   ├── 01_modelagem_chaves.sql       chaves primárias e estrangeiras
│   └── 02_views_tipadas.sql          views com datas e valores convertidos
└── queries/
    ├── 01_receita_por_categoria.sql
    ├── 02_atraso_por_estado.sql
    ├── 03_atraso_vs_avaliacao.sql
    └── 04_ranking_vendedores.sql
```

## Como reproduzir

1. Instale o SQL Server (edição Developer) e o SSMS, e crie um banco chamado `Olist`.
2. Baixe o dataset no Kaggle e importe os 9 CSVs com *Import Flat File*, usando os nomes de tabela da seção "De onde vêm os dados". Importe as colunas de data e de valor (`price`, `freight_value`, `payment_value`) como texto e permita nulos.
3. Rode `scripts/01_modelagem_chaves.sql` e depois `scripts/02_views_tipadas.sql`. O `00_validacao_importacao.sql` reúne as conferências.
4. Rode as consultas de `queries/`.

## Como foi a importação (e onde tropecei)

Importei os 9 CSVs com o assistente *Import Flat File* do SSMS. Os testes de contagem e de integridade passaram, mas a importação teve três problemas (dois deles passavam despercebidos nas contagens).

**1. Preços 100 vezes maiores.** Ao olhar uma amostra de `order_items`, vi um preço de `5890` onde o original é `58.90`. O assistente converteu `price`, `freight_value` e `payment_value` para `float` e, por causa da configuração regional do Windows em português, tratou o ponto como separador de milhar e o removeu. Contagem de linhas e testes de integridade não pegam esse tipo de erro, porque os registros estão todos lá, só com o valor errado.

Como corrigi: apaguei as duas tabelas, reimportei essas colunas como texto e passei a converter de forma explícita nas consultas, com `TRY_CAST(... AS decimal(10,2))`. Para validar, comparei com o dataset original: preço médio de 120,65 e máximo de 6.735,00 em `order_items`.

**2. Cabeçalho não reconhecido.** Em `product_category_name_translation`, o assistente tratou a primeira linha do CSV como dado e nomeou as colunas como `column1` e `column2`. Percebi quando uma consulta falhou com "Invalid column name". Corrigi renomeando as colunas com `sp_rename` e apagando a linha de cabeçalho que tinha entrado como registro. A tabela ficou com 71 linhas, como no arquivo original.

**3. Latitude vazia na geolocalização.** A primeira importação de `geolocation` falhou porque algumas linhas vinham sem latitude e a coluna não aceitava nulos. Reimportei permitindo nulos. Mesmo assim, o assistente avisou que até 1.339 células de latitude e longitude podiam ter sido descartadas (veja "Limitações conhecidas").

Aprendizado: conferir só se "os dados chegaram" não basta. É preciso olhar se os valores fazem sentido e se as colunas têm o nome e o tipo esperados.

## Modelagem: chaves e relacionamentos

Antes de criar cada chave primária, testei se a coluna (ou combinação) era mesmo única e sem nulos. Depois procurei registros órfãos nas 6 relações (nenhum) e só então criei as chaves estrangeiras.

| Tabela | Chave primária |
|---|---|
| customers | `customer_id` |
| orders | `order_id` |
| order_items | `order_id` + `order_item_id` |
| order_payments | `order_id` + `payment_sequential` |
| order_reviews | `review_id` + `order_id` |
| products | `product_id` |
| sellers | `seller_id` |
| product_category_name_translation | `product_category_name` |

Chaves estrangeiras: `orders` para `customers`; `order_items` para `orders`, `products` e `sellers`; `order_payments` para `orders`; `order_reviews` para `orders`.

## O que descobri sobre os dados antes de analisar

- **Cliente tem dois IDs com papéis diferentes.** `customer_id` é único por pedido (99.441), enquanto `customer_unique_id` identifica a pessoa (96.096). Para perguntas sobre clientes recorrentes, uso o segundo.
- **`review_id` sozinho não é único.** São 98.410 valores distintos para 99.224 linhas, então a chave de `order_reviews` precisa ser composta.
- **775 pedidos não têm itens.** Dos 99.441 pedidos, só 98.666 aparecem em `order_items`. Investiguei os 775: 603 estão como `unavailable` e 164 como `canceled`, o que explica a ausência de itens. Sobram 8 pedidos (5 `created`, 2 `invoiced`, 1 `shipped`) que parecem inconsistências do dado original, e os mantive sem alteração. Nas análises de receita, filtro pelo status do pedido para não contar vendas que não aconteceram.
- **Duas categorias sem tradução.** `pc_gamer` e `portateis_cozinha_e_preparadores_de_alimentos` existem em `products`, mas não na tabela de tradução. Por isso não criei a chave estrangeira entre as duas tabelas e uso `LEFT JOIN` com `COALESCE` nas análises por categoria.
- **Datas e valores sem erro de conversão.** Mantive as colunas de data e de valor como texto na carga e medi o que não converte antes de qualquer transformação: com `TRY_CAST`, 0 valores inválidos nas 12 colunas conferidas, e 0 textos vazios disfarçados nas colunas de data de `orders`. Os nulos que existem são esperados: 160 pedidos sem data de aprovação, 1.783 sem data de postagem e 2.965 sem data de entrega.
- **Datas ausentes e status.** Cruzei as datas de entrega ausentes com o status do pedido: os 2.965 nulos concentram-se em pedidos que não chegaram ao fim do fluxo (`shipped`, `canceled`, `unavailable`, `invoiced`, `processing`, `created` e `approved`). Encontrei duas anomalias pequenas: 8 pedidos `delivered` sem data de entrega e 6 `canceled` com data de entrega. Na análise de atrasos considero apenas pedidos `delivered` com data de entrega preenchida (96.470 pedidos).

## Outras decisões

- **Datas, IDs e valores monetários entram como texto** na carga, para a importação não falhar por um formato inesperado e para não repetir o bug dos preços. Os IDs ficam como texto mesmo, porque no Olist são códigos alfanuméricos.
- **CEP como texto**, para não perder o zero à esquerda e conseguir juntar `customers` com `geolocation`.
- **Conversão em views.** As tabelas originais ficam intactas. As views `vw_orders`, `vw_order_items`, `vw_order_payments`, `vw_order_reviews` e `vw_products` convertem datas e valores com `TRY_CAST` e trazem a categoria já traduzida, e as consultas de análise leem só as views. Conferi que cada view devolve o mesmo número de linhas da tabela de origem.

## Resultados

### 1. Quais categorias geram mais receita?

Considerei só pedidos `delivered` e só o valor dos produtos (sem frete): `delivered` é o único status em que a venda se concretizou (pedidos `shipped` ou `invoiced` ainda podem ser cancelados), e o frete não é receita de produto. `health_beauty` lidera com R$ 1,23 milhão (9,3% da receita), seguida de `watches_gifts` (8,8%) e `bed_bath_table` (7,7%). As 5 maiores categorias respondem por cerca de 40% da receita, e as 10 maiores por cerca de 62%. Na outra ponta, as 28 categorias de menor receita somam cerca de 1,5%.

Receita e volume contam histórias diferentes: `bed_bath_table` é a que mais vende em quantidade (10.953 itens), mas está em 3º em receita, porque o ticket médio é baixo (R$ 93). `watches_gifts` é a 2ª com bem menos itens (5.859) e ticket de R$ 199. `computers` vende só 199 itens, com ticket perto de R$ 1.100.

O ticket médio separa dois perfis: categorias de ticket alto e pouco volume, como `home_appliances_2` (R$ 467), `musical_instruments` (R$ 283) e `small_appliances` (R$ 278), e categorias de ticket baixo, como `electronics` (R$ 57) e `telephony` (R$ 70), que dependem de volume para render. Olhar só a receita esconde essa diferença. Nas últimas posições, com 2 a 14 itens vendidos, o ticket médio varia demais para sustentar uma conclusão.

Os produtos sem categoria somam R$ 170,7 mil (1,3% da receita) e aparecem como `sem_categoria`. As duas categorias sem tradução (`pc_gamer` e `portateis_cozinha_e_preparadores_de_alimentos`) aparecem com o nome em português e somam R$ 5,2 mil (0,04%), então o tratamento escolhido para elas praticamente não altera o resultado.

Conferi o total por quatro caminhos (com e sem o JOIN de produtos, somando as 74 categorias e a partir das tabelas originais, sem as views): todos fecharam em R$ 13.221.498,11 sobre 110.197 itens, e nenhum preço ficou nulo na conversão.

Consulta: [`queries/01_receita_por_categoria.sql`](queries/01_receita_por_categoria.sql)

### 2. Em quais estados as entregas mais atrasam?

Defini atraso como entrega em dia posterior ao dia estimado (comparando só a data) e considerei os pedidos `delivered` com data de entrega preenchida (96.470 pedidos), agrupados pelo estado do cliente. A taxa nacional é de 6,77% (6.534 pedidos). A soma dos 27 estados fecha com os 96.470 pedidos e com os 6.534 atrasos do total nacional.

Os 9 estados do Nordeste ficam acima da média: `AL` lidera com 21,41%, seguido de `MA` (17,43%), `SE` (15,22%), `PI` (13,87%) e `CE` (13,76%). `RJ` chama atenção pelo peso: 12,11% de atraso em 12.350 pedidos, cerca de 1,8 vez a média, e junto com `SP` responde por metade de todos os atrasos do país (3.315 de 6.534), porque os dois concentram o volume.

`SP` tem taxa abaixo da média (4,49%) apesar de reunir 42% dos pedidos. As menores taxas aparecem em estados do Norte (`AM` 2,76%, `RO` 2,88%, `AP` 2,99%), o que contraria a expectativa de que a distância sempre aumenta o atraso. Todos esses estados têm poucos pedidos (menos de 250), e as taxas de estados pequenos oscilam muito: `RR`, por exemplo, tem 12,20%, mas são só 5 atrasos em 41 pedidos.

Consulta: [`queries/02_atraso_por_estado.sql`](queries/02_atraso_por_estado.sql)

### 3. Atraso na entrega derruba a nota que o cliente dá?

Usei a mesma definição de atraso da pergunta 2 e considerei os pedidos `delivered` com as duas datas e pelo menos uma avaliação (95.824 pedidos). Como 547 pedidos têm mais de uma avaliação, tirei a média das notas por pedido antes de comparar. Os dois grupos somam os 95.824 pedidos, e as 3 faixas de atraso somam os 6.381 atrasados.

Pedidos atrasados recebem notas bem menores: nota média de 2,27 contra 4,29 nos pedidos no prazo, uma diferença de 2 pontos. E 62,4% dos pedidos atrasados ficam com nota média de até 2, contra 9,2% dos entregues no prazo, cerca de 7 vezes mais.

O estrago começa no primeiro dia: de 1 a 3 dias de atraso, a nota média já cai para 3,29 (1 ponto a menos). Em 4 a 7 dias ela vai a 2,11, e acima de 7 dias a 1,70. Esse último grupo tem 2.781 pedidos, 44% de todos os atrasados.

Isso mostra que pedidos atrasados têm nota menor, mas não prova que o atraso é a causa: um pedido atrasado pode ter outros problemas junto.

Consulta: [`queries/03_atraso_vs_avaliacao.sql`](queries/03_atraso_vs_avaliacao.sql)

### 4. Quais vendedores concentram a maior parte das vendas?

Usei a mesma base da pergunta 1 (pedidos `delivered`, só o valor dos produtos, R$ 13,2 milhões). Dos 3.095 vendedores cadastrados, 2.970 venderam em pedidos entregues. O dataset é anonimizado, então os vendedores aparecem só como código.

A receita é concentrada em um grupo, e não em um nome: 127 vendedores (4,3%) respondem por metade da receita, 533 (17,9%) por 80% e 889 (29,9%) por 90%, um padrão próximo da regra 80/20. O maior vendedor responde por apenas 1,72% da receita e os 10 maiores por 13,3%, então nenhum vendedor isolado sustenta o negócio.

O topo mistura estratégias diferentes: o 1º vendeu 1.148 itens a cerca de R$ 198 cada, e o 2º vendeu só 400 itens a cerca de R$ 545, com receita parecida. Os vendedores com poucas vendas podem ter entrado no marketplace no fim do período, então não necessariamente são pequenos.

Consulta: [`queries/04_ranking_vendedores.sql`](queries/04_ranking_vendedores.sql)

## Limitações conhecidas

- **Geolocalização:** a importação avisou que até 1.339 células de latitude e longitude podiam ter sido descartadas. Essas colunas não entram nas 4 perguntas, e [resultado da contagem de nulos].
- **Só pedidos `delivered`:** receita e atraso consideram apenas pedidos entregues, então pedidos em andamento ficam de fora.
- **Receita sem frete:** o valor analisado é o dos produtos (`price`).
- **Correlação, não causa:** a análise mostra que pedidos atrasados têm nota menor, mas não prova que o atraso é o motivo.
- **Dados anonimizados e de 2016 a 2018:** vendedores aparecem só como código, e os resultados descrevem aquele período.

## Próximos passos

- [x] Importar e validar as 9 tabelas
- [x] Definir chaves primárias e estrangeiras
- [x] Validar datas e valores (0 inválidos, nulos explicados)
- [x] Converter datas e valores em views tipadas
- [x] Responder às 4 perguntas de negócio
- [ ] Escrever conclusões e recomendações
- [ ] Montar o dashboard

## Autor

Pedro Mardegam · [https://www.linkedin.com/feed/]
