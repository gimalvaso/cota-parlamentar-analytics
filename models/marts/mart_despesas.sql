-- OBT de despesas: uma nota por linha, com deputado, partido na data da nota, fornecedor e
-- todos os sinais (da nota, do fornecedor e do deputado). Base da visão geral do painel.

with notas as (
    select * from {{ ref('int_despesas_sinais') }}
),

despesas as (
    select * from {{ ref('stg_camara__despesas') }}
),

fornecedores as (
    select * from {{ ref('mart_fornecedores') }}
),

deputados_uf as (
    select deputado_id, sinal_acima_pares_uf from {{ ref('int_deputados_comparados_uf') }}
)

select
    n.despesa_id,

    -- Quando
    d.competencia,
    d.ano,
    d.mes,
    d.data_emissao,
    d.emitida_em,

    -- Quem gastou
    n.cota_id,
    n.deputado_id,
    d.nome_parlamentar,
    n.eh_lideranca,
    n.uf,
    n.partido,
    n.origem_partido,

    -- Com o quê
    n.subcota_id,
    d.subcota,
    d.especificacao,
    d.tipo_documento,
    d.numero_nota,
    d.url_documento,

    -- Com quem
    f.fornecedor_id,
    f.documento_exibicao,
    f.tipo_fornecedor,
    f.nome_fornecedor,
    f.razao_social,
    f.cnae_principal,

    -- Quanto. Somar só valor_liquido (ver decisão 002 e o staging).
    n.valor_liquido,
    d.valor_glosa,

    -- Sinais da nota
    n.compatibilidade_cnae,
    n.sinal_cnae_incompativel,
    n.sinal_fim_de_semana_ou_feriado,
    n.sinal_nota_repetida,

    -- Sinais do fornecedor e do deputado, repetidos em cada nota para filtrar o painel
    f.sinal_empresa_recente,
    f.sinal_fornecedor_exclusivo,
    f.pontuacao as pontuacao_fornecedor,
    f.em_foco as fornecedor_em_foco,
    u.sinal_acima_pares_uf
from notas as n
inner join despesas as d using (despesa_id)
inner join fornecedores as f on f.documento_fornecedor = n.documento_fornecedor
left join deputados_uf as u on u.deputado_id = n.deputado_id
