# Eficiência econômico-esportiva dos clubes brasileiros de futebol da Série A entre 2021 e 2025: uma aplicação da Análise Envoltória de Dados

Este repositório reúne o código e os dados utilizados no Trabalho de Conclusão de
Curso em Ciências Econômicas da Universidade Federal do Rio Grande do Sul
(UFRGS), que analisa a eficiência econômico-esportiva dos clubes participantes
da Série A do Campeonato Brasileiro entre 2021 e 2025.

**Autor:** Alexandre Oliveira de Araujo  
**Orientador:** Prof. Giacomo Balbinotto Neto  
**Instituição:** Universidade Federal do Rio Grande do Sul (UFRGS)  
**Ano:** 2026

## Sobre a pesquisa

O estudo investiga em que medida os recursos econômico-financeiros dos clubes
se relacionam com seu desempenho esportivo e como diferentes combinações de
recursos e resultados se posicionam em relação às melhores práticas observadas.

A amostra reúne 94 observações clube-temporada, distribuídas entre cinco modelos
anuais independentes. Cada modelo compara os clubes com dados válidos na
respectiva temporada.

A análise principal utiliza a **Análise Envoltória de Dados (DEA)**, pelo modelo
BCC, com retornos variáveis de escala e orientação a produto.

| Tipo | Variável | Unidade |
|---|---|---|
| Insumo | Ativo total | Milhões de reais de 2025 |
| Insumo | Gastos com futebol | Milhões de reais de 2025 |
| Produto | Aproveitamento de pontos na Série A | Proporção dos pontos possíveis |

Os valores financeiros foram corrigidos pelo IPCA para a base de 2025 antes da
execução do código. O script não aplica uma nova correção monetária.

## Análises realizadas

O script contempla as seguintes etapas:

1. **DEA anual:** estimação dos escores de eficiência, fatores de expansão,
   projeções de aproveitamento, folgas e unidades de referência.
2. **Correlações de Spearman:** associação entre os recursos financeiros e o
   aproveitamento esportivo em cada temporada.
3. **Análise de sensibilidade:** comparação do modelo principal com uma
   especificação alternativa que utiliza apenas os gastos com futebol como
   insumo.
4. **Índice de Malmquist bienal:** comparação das participações consecutivas de
   um mesmo clube diante de uma referência comum às duas temporadas, incluindo
   a decomposição do índice e os resumos por transição.

A análise bienal é complementar à DEA anual. Na especificação com retornos
variáveis de escala utilizada neste trabalho, o índice não deve ser
interpretado como uma medida completa da variação da produtividade total dos
fatores.

## Arquivos

| Arquivo | Descrição |
|---|---|
| `analises_tcc_dea_futebol.R` | Código das análises em R. |
| `base_dea_wide.xlsx` | Base de dados utilizada nas estimativas. |

<!--
## Trabalho completo

O trabalho completo está disponível no Lume, repositório institucional da
Universidade Federal do Rio Grande do Sul:

[Consultar o TCC no Lume](INSERIR_LINK_DO_LUME)
-->

## Como executar

### 1. Instale o R e os pacotes necessários

O código foi desenvolvido para execução no R. Para instalar os pacotes
necessários, execute uma vez:

```r
install.packages(c("Benchmarking", "readxl", "writexl"))
```

### 2. Organize os arquivos

Mantenha o script e a base de dados na mesma pasta. A planilha deve se chamar
`base_dea_wide.xlsx`, e sua primeira aba deve conter as seguintes colunas:

| Coluna | Conteúdo esperado |
|---|---|
| `Clube` | Nome do clube. |
| `Ano` | Temporada. |
| `Aproveitamento` | Aproveitamento de pontos em proporção, entre 0 e 1. |
| `Ativo_real` | Ativo total em reais de 2025. |
| `Despesas_Real` | Gastos com futebol em reais de 2025. |

Cada linha deve representar uma observação clube-temporada. Os nomes das colunas
devem ser mantidos conforme apresentados na tabela.

### 3. Execute o script

No RStudio, defina a pasta dos arquivos como diretório de trabalho, abra
`analises_tcc_dea_futebol.R` e execute o código.

O script gera arquivos com os resultados da DEA, das correlações, da análise de
sensibilidade e do Malmquist bienal.

## Interpretação dos resultados

Os escores da DEA representam **medidas de eficiência relativa**, condicionadas
às variáveis e aos clubes incluídos em cada modelo anual.

As projeções e as folgas indicam diferenças em relação às referências
estimadas. Elas não constituem previsões de desempenho nem recomendações
automáticas de redução de ativos ou gastos.

Os resultados dependem das informações disponíveis, da seleção das variáveis e
da composição da amostra. As fronteiras anuais são estimadas separadamente;
portanto, a simples comparação dos escores entre anos não mede, por si só,
variação de produtividade.

## Dados e fontes

Os dados econômico-financeiros foram extraídos das demonstrações financeiras
dos clubes, e os dados esportivos foram obtidos a partir das classificações
oficiais do Campeonato Brasileiro.

A descrição das variáveis, das fontes, dos tratamentos realizados e dos
critérios de exclusão das observações está disponível no trabalho completo.

## Contato

**Alexandre Oliveira de Araujo**

- LinkedIn: [https://www.linkedin.com/in/alexandreoaraujo/](https://www.linkedin.com/in/alexandreoaraujo/)
- E-mail: [alexandre_oaraujo@hotmail.com](mailto:alexandre_oaraujo@hotmail.com)
