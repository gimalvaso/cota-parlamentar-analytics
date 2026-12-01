# 004 — Como os sinais viram ranking, e o que o painel não mostra

**Status:** aceita · **Data:** 2026-11-25

## Contexto

Sozinho, cada sinal da decisão 003 tem falso positivo: 1.227 fornecedores com R$ 10 mil ou mais têm exatamente um sinal, e R$ 271,6 mi passam por eles. Uma lista desse tamanho não aponta onde olhar. O ranking precisa premiar quem **acumula** sinais.

O painel é público, e parte dos fornecedores é pessoa física.

## Ranking de fornecedores

Cada fornecedor recebe 1 ponto por sinal:

| Sinal | Quando pontua |
|---|---|
| Empresa recente | sinal 1 da decisão 003 |
| Fornecedor exclusivo | sinal 3 da decisão 003 |
| CNAE incompatível | alguma nota com `compatibilidade_cnae = 'nenhuma'` |
| Nota repetida | 10% ou mais do valor em notas repetidas (a mediana entre quem tem alguma é 15%) |
| Fim de semana | 50% ou mais do valor avaliável em fim de semana ou feriado (o p90 entre quem tem algum) |

E 0,5 ponto quando o CNAE só bate por um secundário (sinal fraco, ver decisão 003).

**Em foco = 2 pontos ou mais.** O funil, para fornecedores com R$ 10 mil ou mais:

| Sinais | Fornecedores | Valor |
|---|---|---|
| 0 | 5.722 | R$ 420,8 mi |
| 1 | 1.227 | R$ 271,6 mi |
| 2 | 135 | R$ 33,0 mi |
| 3 ou mais | 19 | R$ 4,8 mi |

Com o peso do secundário, ficam em foco 154 fornecedores e R$ 37,7 mi. O topo é dominado por um padrão: agência de comunicação aberta pouco antes da primeira nota, que só atende um deputado e repete número de nota. A posição no ranking ordena pela pontuação e, no empate, pelo valor recebido.

## Ranking de deputados

Pela **parte do gasto que passou por fornecedores em foco**, e não pelo valor: ordenar por valor só repetiria quem gasta mais. Entram os 266 deputados com 6 meses ou mais de despesa (o mesmo corte do sinal 5) e alguma parte em foco. O sinal 5 (acima dos pares da UF) aparece ao lado, sem entrar na ordem: ele mede quanto se gasta, não com quem.

Lideranças partidárias (R$ 3,95 mi) ficam fora do ranking de deputados e continuam na OBT.

## Privacidade

- **CPF de fornecedor pessoa física** sai mascarado no padrão dos portais do governo: `***.456.789-**`.
- **CPF dentro do nome:** razão social e nome de MEI antigo trazem o CPF do dono no próprio nome (437 nomes digitados nas notas e 1 razão social). A macro `mascarar_cpf` mascara qualquer sequência de 11 dígitos isolada dentro do texto; a raiz de CNPJ no nome de MEI novo ("50.581.822 NOME") fica, porque é de empresa.
- **Teste `assert_sem_cpf_exposto`** (severidade `error`) varre as colunas de texto que vão para o painel.
- O documento sem máscara fica só em `mart_fornecedores.documento_fornecedor`, para joins no dbt, e não vai para o painel; a chave para o painel é `fornecedor_id`, um hash.
- O dado completo continua público no arquivo da Câmara; a máscara é para o painel não ser o lugar que o espalha.

## Limites ajustáveis

Em `vars` do `dbt_project.yml`: `sinal_fornecedor_nota_repetida_parte_minima` (0,1), `sinal_fornecedor_fim_de_semana_parte_minima` (0,5), `ranking_peso_cnae_so_secundario` (0,5) e `ranking_pontuacao_minima_em_foco` (2).

## Consequências

- O ranking favorece fornecedores consultados na Receita: os sinais 1 e 2 só existem para eles (74,9% do valor pago a PJ). Fornecedor ainda não consultado só pontua por exclusividade, nota repetida e fim de semana.
- O hash de `fornecedor_id` não é anonimização: CPF tem poucos valores possíveis e o hash pode ser revertido por força bruta. Por isso o painel não depende dele para esconder nada.
