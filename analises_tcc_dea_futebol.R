# Analises do TCC: clubes da Serie A, 2021-2025.
# Execute no R/RStudio; mantenha base_dea_wide.xlsx na pasta de trabalho.
# Aproveitamento em proporcao; valores financeiros em reais ja corrigidos para 2025.
# Confira os resultados gerados com a base e os numeros finais do TCC.

# DEA BCC orientada a output, por temporada.
# Bogetoft e Otto (2011), Benchmarking with DEA, SFA, and R.
# Instale uma vez: install.packages(c("Benchmarking", "readxl", "writexl"))

# 1. Ler a base: aproveitamento em proporção; valores financeiros em reais.
arquivo <- "base_dea_wide.xlsx"
dados <- as.data.frame(readxl::read_excel(arquivo, sheet = 1))
dados <- dados[c("Clube", "Ano", "Aproveitamento", "Ativo_real", "Despesas_Real")]
names(dados) <- c("clube", "ano", "aproveitamento", "ativo_real", "despesas_real")
dados$clube <- trimws(as.character(dados$clube))
dados$clube[!is.na(dados$clube) & dados$clube == ""] <- NA_character_
dados <- dados[is.na(dados$ano) | dados$ano %in% 2021:2025, ]
excluidos <- dados[!complete.cases(dados), ]
dados <- dados[complete.cases(dados), ]
dados <- dados[order(dados$ano, dados$clube), ]
stopifnot(!anyDuplicated(dados[c("clube", "ano")]),
          all(is.finite(as.matrix(dados[-1]))),
          all(dados$aproveitamento > 0 & dados$aproveitamento <= 1),
          all(dados$ativo_real > 0), all(dados$despesas_real > 0))
dados$aproveitamento <- dados$aproveitamento * 100
dados$ativo_real <- dados$ativo_real / 1e6
dados$despesas_real <- dados$despesas_real / 1e6

# 2. Estimar uma fronteira para cada ano.
escores <- metas <- benchmarks <- list()
tol <- 1e-6
for (ano in sort(unique(dados$ano))) {
  b <- dados[dados$ano == ano, ]
  X <- as.matrix(b[c("ativo_real", "despesas_real")]) # R$ milhões
  Y <- as.matrix(b["aproveitamento"])      # percentual
  stopifnot(nrow(b) >= 3)
  # Normalização pelas médias: estabilidade numérica e folgas comparáveis.
  # Os escores não mudam; a fase II maximiza a soma das folgas normalizadas.
  escala_x <- colMeans(X)
  escala_y <- colMeans(Y)
  modelo <- Benchmarking::dea(sweep(X, 2, escala_x, "/"),
                              sweep(Y, 2, escala_y, "/"), RTS = "vrs", ORIENTATION = "out", SLACK = TRUE)
  phi <- as.numeric(Benchmarking::eff(modelo))
  L <- Benchmarking::lambda(modelo, KEEPREF = TRUE) # lambdas da fase II
  stopifnot(all(is.finite(phi)), all(phi >= 1 - tol),
            all(is.finite(L)), all(abs(rowSums(L) - 1) < tol))
  sx <- as.matrix(modelo$sx)
  sy <- as.matrix(modelo$sy)
  tem_folga <- apply(cbind(sx, sy), 1, function(z) any(z > tol))
  sx[abs(sx) <= tol] <- 0
  sy[abs(sy) <= tol] <- 0
  folga_x <- sweep(sx, 2, escala_x, "*")
  folga_y <- as.numeric(sweep(sy, 2, escala_y, "*"))
  # Um único output positivo tem folga de output nula no ótimo radial.
  stopifnot(all(abs(sy) < tol), all(sx >= -tol))
  
  escores[[as.character(ano)]] <- data.frame(clube = b$clube, ano = ano,
                                             eficiencia = 1 / phi, fator_expansao = phi, expansao_pct = 100 * (phi - 1),
                                             classificacao = ifelse(abs(phi - 1) < tol,
                                                                    ifelse(tem_folga, "Radialmente eficiente com folgas", "Eficiente sem folgas"),
                                                                    "Ineficiente"))
  
  # Metas da fase II: X* = X - s^- ; Y* = phi Y + s^+.
  alvo_x <- L %*% X
  alvo_y <- as.numeric(L %*% Y)
  stopifnot(max(abs(sweep(alvo_x - (X - folga_x), 2, escala_x, "/"))) < 10 * tol,
            max(abs(alvo_y - (phi * as.numeric(Y) + folga_y))) / escala_y < 10 * tol)
  metas[[as.character(ano)]] <- data.frame(clube = b$clube, ano = ano,
                                           aproveitamento_observado_pct = b$aproveitamento,
                                           aproveitamento_meta_pct = alvo_y, ganho_pp = alvo_y - b$aproveitamento,
                                           ativo_observado_mi = b$ativo_real, ativo_meta_mi = alvo_x[, 1],
                                           folga_ativo_mi = folga_x[, 1],
                                           despesas_observadas_mi = b$despesas_real, despesas_meta_mi = alvo_x[, 2],
                                           folga_despesas_mi = folga_x[, 2], folga_output_pp = folga_y)
  
  pos <- which(L > 1e-7, arr.ind = TRUE)
  benchmarks[[as.character(ano)]] <- data.frame(ano = ano,
                                                clube = b$clube[pos[, 1]], benchmark = b$clube[pos[, 2]], lambda = L[pos])
}
# E=0,80 corresponde a expansão de 25%. Folgas são ajustes adicionais.
# E=1 com folgas indica eficiência radial; eficiência plena exige folgas nulas.

# 3. Consolidar tabelas e contar benchmarks, sem autorreferência.
escores <- do.call(rbind, escores)
metas <- do.call(rbind, metas)
benchmarks <- do.call(rbind, benchmarks)
pares_outros <- benchmarks[benchmarks$clube != benchmarks$benchmark, ]
frequencia <- data.frame(ano = integer(), benchmark = character(), n_referencias = integer())
if (nrow(pares_outros) > 0) frequencia <- aggregate(
  list(n_referencias = rep(1L, nrow(pares_outros))), pares_outros[c("ano", "benchmark")], sum)
resumo <- aggregate(eficiencia ~ ano, escores, mean)
names(resumo)[2] <- "eficiencia_media"
evolucao <- reshape(escores[c("clube", "ano", "eficiencia")],
                    idvar = "clube", timevar = "ano", direction = "wide")
tabelas <- list(Resumo = resumo, Escores = escores, Metas_folgas = metas,
                Benchmarks = benchmarks, Frequencia = frequencia, Evolucao = evolucao,
                Exclusoes = excluidos)
tabelas <- lapply(tabelas, function(z) { rownames(z) <- NULL; z })

# 4. Mostrar resultados: arredondar apenas para leitura.
mostrar <- function(z) {
  numericas <- vapply(z, is.numeric, logical(1))
  z[numericas] <- lapply(z[numericas], round, 4)
  print(z, row.names = FALSE)
}
options(width = 140)
for (nome in c("Resumo", "Escores", "Benchmarks", "Frequencia")) {
  cat("\n", nome, "\n")
  mostrar(tabelas[[nome]])
}
cat("\nMetas esportivas (%) e ganho em pontos percentuais\n")
mostrar(metas[c("clube", "ano", "aproveitamento_observado_pct",
                "aproveitamento_meta_pct", "ganho_pp")])
cat("\nFolgas dos inputs (R$ milhões) e do output (p.p.)\n")
mostrar(metas[c("clube", "ano", "folga_ativo_mi", "folga_despesas_mi", "folga_output_pp")])

# Correlação de Spearman por temporada.
# Testes bilaterais, com aproximação assintótica e sem ajuste por testes múltiplos.
tabelas$Correlacoes <- do.call(rbind, lapply(
  sort(unique(dados$ano)),
  function(ano) {
    b <- dados[dados$ano == ano, ]
    
    teste_ativo <- cor.test(
      b$ativo_real, b$aproveitamento,
      method = "spearman",
      alternative = "two.sided",
      exact = FALSE
    )
    
    teste_despesas <- cor.test(
      b$despesas_real, b$aproveitamento,
      method = "spearman",
      alternative = "two.sided",
      exact = FALSE
    )
    
    data.frame(
      ano = ano,
      n_clubes = nrow(b),
      rho_ativo_aproveitamento = unname(teste_ativo$estimate),
      p_ativo_aproveitamento = teste_ativo$p.value,
      rho_despesas_aproveitamento = unname(teste_despesas$estimate),
      p_despesas_aproveitamento = teste_despesas$p.value
    )
  }
))
rownames(tabelas$Correlacoes) <- NULL

cat("\nCorrelação de Spearman por temporada\n")
print(tabelas$Correlacoes, row.names = FALSE, digits = 4)


# Analise de sensibilidade: modelo BCC somente com despesas.
sensibilidade <- do.call(rbind, lapply(sort(unique(dados$ano)), function(ano) {
  b <- dados[dados$ano == ano, ]
  X <- as.matrix(b["despesas_real"]); Y <- as.matrix(b["aproveitamento"])
  m <- Benchmarking::dea(sweep(X, 2, colMeans(X), "/"),
    sweep(Y, 2, colMeans(Y), "/"), RTS = "vrs", ORIENTATION = "out", SLACK = TRUE)
  phi <- as.numeric(Benchmarking::eff(m))
  if (any(!is.finite(phi)) || any(phi < 1 - tol)) stop("Falha no modelo de sensibilidade.")
  folga <- apply(cbind(as.matrix(m$sx), as.matrix(m$sy)), 1, function(z) any(z > tol))
  p <- escores[escores$ano == ano, ]
  stopifnot(identical(as.character(p$clube), as.character(b$clube)))
  data.frame(clube = b$clube, ano = ano, escore_principal = p$eficiencia,
    escore_gastos = 1 / phi, reducao = p$eficiencia - 1 / phi,
    eficiente_principal = p$classificacao == "Eficiente sem folgas",
    eficiente_gastos = abs(phi - 1) < tol & !folga)
}))
rownames(sensibilidade) <- NULL
if (any(sensibilidade$escore_gastos > sensibilidade$escore_principal + 10 * tol))
  warning("Escore alternativo acima do principal; confira os resultados.")
tabelas$Sensibilidade_clubes <- sensibilidade
tabelas$Sensibilidade_resumo <- do.call(rbind, lapply(sort(unique(dados$ano)), function(ano) {
  s <- sensibilidade[sensibilidade$ano == ano, ]
  data.frame(ano = ano, clubes = nrow(s), media_principal = mean(s$escore_principal),
    media_gastos = mean(s$escore_gastos), mediana_principal = median(s$escore_principal),
    mediana_gastos = median(s$escore_gastos), eficientes_principal = sum(s$eficiente_principal),
    eficientes_gastos = sum(s$eficiente_gastos),
    eficientes_preservados = sum(s$eficiente_principal & s$eficiente_gastos),
    rho_escores = cor(s$escore_principal, s$escore_gastos, method = "spearman"))
}))
tabelas$Resumo <- do.call(rbind, lapply(sort(unique(escores$ano)), function(ano) {
  e <- escores[escores$ano == ano, ]
  data.frame(ano = ano, clubes = nrow(e), media = mean(e$eficiencia),
    mediana = median(e$eficiencia), desvio_padrao = sd(e$eficiencia),
    minimo = min(e$eficiencia), maximo = max(e$eficiencia),
    eficientes = sum(e$classificacao == "Eficiente sem folgas"))
}))
tabelas$Base_utilizada <- dados
if (!identical(as.integer(table(factor(dados$ano, levels = 2021:2025))),
               c(19L, 19L, 18L, 19L, 19L)))
  warning("A quantidade de clubes difere da amostra do TCC; confira a base.")

# 5. Exportar tudo para um único Excel, sem arredondamento.
writexl::write_xlsx(tabelas, "resultados_dea.xlsx")
# No RStudio, também é possível abrir tabelas: View(tabelas$Metas_folgas).
# Escores anuais medem posição relativa; sua variação não mede produtividade.
# Lambdas/metas podem ter soluções alternativas. Folgas não são cortes recomendados.


# MALMQUIST BIENAL: ANALISE COMPLEMENTAR

# Malmquist bienal radial: retornos variaveis e orientacao a output.
# Pastor, Asmild e Lovell (2011). DOI: 10.1016/j.seps.2010.09.001.
# Formulacao VRS: Asmild (2026), secao 2.2. DOI: 10.1007/s11123-026-00801-w.
# Os insumos JA estao corrigidos. Este codigo nao aplica deflacao.
# O indice VRS nao deve ser interpretado como medida completa de variacao da PTF.

# Instale uma vez, se necessario:
# install.packages(c("Benchmarking", "readxl", "writexl"))

arquivo <- "base_dea_wide.xlsx"
arquivo_saida <- "resultados_malmquist_bienal_vrs.xlsx"
coluna_ativo <- "Ativo_real"
coluna_despesas <- "Despesas_Real"

# 1. Ler as variaveis corrigidas: uma linha por clube e temporada.
dados <- as.data.frame(readxl::read_excel(arquivo, sheet = 1))
dados <- dados[c("Clube", "Ano", "Aproveitamento", coluna_ativo, coluna_despesas)]
names(dados) <- c("clube", "ano", "aproveitamento", "ativo", "despesas")
dados$clube <- trimws(as.character(dados$clube))
dados$clube[dados$clube == ""] <- NA_character_
dados <- dados[!is.na(dados$ano) & dados$ano %in% 2021:2025, ]
excluidos <- dados[!complete.cases(dados), ]
dados <- dados[complete.cases(dados), ]

numericas <- c("ano", "aproveitamento", "ativo", "despesas")
stopifnot(nrow(dados) > 0, !anyDuplicated(dados[c("clube", "ano")]),
          all(vapply(dados[numericas], is.numeric, logical(1))),
          all(is.finite(as.matrix(dados[numericas]))),
          all(as.matrix(dados[c("aproveitamento", "ativo", "despesas")]) > 0),
          all(dados$aproveitamento <= 1))

# Valores financeiros em milhoes de reais, apenas para estabilidade numerica.
dados[c("ativo", "despesas")] <- dados[c("ativo", "despesas")] / 1e6
dados <- dados[order(dados$ano, dados$clube), ]

# 2. Distancia orientada a output: D = 1/phi.
distancia <- function(avaliados, referencia) {
  phi <- Benchmarking::dea(
    X = as.matrix(avaliados[c("ativo", "despesas")]),
    Y = as.matrix(avaliados["aproveitamento"]),
    XREF = as.matrix(referencia[c("ativo", "despesas")]),
    YREF = as.matrix(referencia["aproveitamento"]),
    RTS = "vrs", ORIENTATION = "out", FAST = TRUE
  )
  if (any(!is.finite(phi) | phi <= 0)) {
    stop("Falha na estimacao DEA. Verifique os dados e os avisos do programa.")
  }
  1 / phi
}

# 3. Calcular o indice e a decomposicao para um par de temporadas.
calcular_bienal <- function(ano_inicial, ano_final) {
  a <- dados[dados$ano == ano_inicial, ]
  b <- dados[dados$ano == ano_final, ]
  comuns <- intersect(a$clube, b$clube)
  if (length(comuns) == 0) stop("Nao ha clubes comuns nas temporadas escolhidas.")

  a_comuns <- a[match(comuns, a$clube), ]
  b_comuns <- b[match(comuns, b$clube), ]

  # A fronteira bienal reune TODOS os clubes validos dos dois anos.
  # O indice e calculado somente para os clubes presentes em ambos.
  referencia_bienal <- rbind(a, b)
  e0 <- distancia(a_comuns, a)
  e1 <- distancia(b_comuns, b)
  b0 <- distancia(a_comuns, referencia_bienal)
  b1 <- distancia(b_comuns, referencia_bienal)

  # M_B = D_B(t+1)/D_B(t); EC = D_(t+1)(t+1)/D_t(t).
  # FT = [D_B(t+1)/D_(t+1)(t+1)] / [D_B(t)/D_t(t)].
  # Identidade: M_B = EC * FT. Interpretar cada componente conforme o TCC.
  data.frame(
    clube = comuns, ano_inicial = ano_inicial, ano_final = ano_final,
    eficiencia_inicial = e0, eficiencia_final = e1,
    distancia_bienal_inicial = b0, distancia_bienal_final = b1,
    mudanca_eficiencia = e1 / e0,
    deslocamento_fronteira = (b1 / e1) / (b0 / e0),
    malmquist_bienal = b1 / b0
  )
}

# 4. Transicoes consecutivas: 2021-2022, 2022-2023, 2023-2024 e 2024-2025.
transicoes <- do.call(rbind, lapply(2021:2024, function(ano) {
  calcular_bienal(ano, ano + 1)
}))
rownames(transicoes) <- NULL


# Sintese por transicao. A media dos indices e geometrica.
if (nrow(transicoes) != 57) warning("Numero de comparacoes diferente de 57; confira a base.")
stopifnot(all(abs(transicoes$malmquist_bienal -
  transicoes$mudanca_eficiencia * transicoes$deslocamento_fronteira) < 1e-6))
media_geo <- function(x) exp(mean(log(x)))
resumo_bienal <- do.call(rbind, lapply(2021:2024, function(ano) {
  x <- transicoes[transicoes$ano_inicial == ano, ]; m <- x$malmquist_bienal
  data.frame(ano_inicial = ano, ano_final = ano + 1, clubes = nrow(x),
    minimo = min(m), maximo = max(m), media_geometrica = media_geo(m),
    mediana = median(m), desvio_padrao = sd(m),
    media_geo_eficiencia = media_geo(x$mudanca_eficiencia),
    media_geo_fronteira = media_geo(x$deslocamento_fronteira),
    aumento = sum(m > 1 + 1e-6), reducao = sum(m < 1 - 1e-6),
    estabilidade = sum(abs(m - 1) <= 1e-6))
}))

# 5. Exportar os resultados individuais em Excel e CSV, sem arredondar.
writexl::write_xlsx(
  list(transicoes = transicoes, resumo = resumo_bienal, excluidos = excluidos),
  arquivo_saida
)

base_saida <- tools::file_path_sans_ext(arquivo_saida)
csv_transicoes <- paste0(base_saida, "_transicoes.csv")
csv_excluidos <- paste0(base_saida, "_excluidos.csv")

# CSV com ponto e virgula como separador e virgula decimal.
write.csv2(transicoes, csv_transicoes,
           row.names = FALSE, fileEncoding = "UTF-8")
write.csv2(excluidos, csv_excluidos,
           row.names = FALSE, fileEncoding = "UTF-8")

message("Excel salvo em: ", normalizePath(arquivo_saida, mustWork = FALSE))
message("CSV das transicoes: ", normalizePath(csv_transicoes, mustWork = FALSE))
message("CSV dos excluidos: ", normalizePath(csv_excluidos, mustWork = FALSE))

writeLines(capture.output(sessionInfo()), "sessionInfo_tcc.txt", useBytes = TRUE)
