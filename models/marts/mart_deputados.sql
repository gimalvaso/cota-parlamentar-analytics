-- Um deputado por linha (lideranças ficam de fora): quanto gastou, como se compara aos pares da
-- UF e quanto do gasto passou por fornecedores em foco. Base do ranking de deputados.
-- O ranking ordena pela parte do gasto em fornecedores em foco, e não pelo valor: senão ele
-- só repetiria quem gasta mais.

with notas as (
    select n.*, d.nome_parlamentar, d.competencia, f.em_foco as fornecedor_em_foco
    from {{ ref('int_despesas_sinais') }} as n
    inner join {{ ref('stg_camara__despesas') }} as d on d.despesa_id = n.despesa_id
    inner join {{ ref('int_fornecedores_pontuacao') }} as f on f.documento_fornecedor = n.documento_fornecedor
    where not n.eh_lideranca
),

deputados as (
    select
        deputado_id,
        arg_max(nome_parlamentar, referencia_em) as nome,
        arg_max(partido, referencia_em) as partido_atual,
        any_value(uf) as uf,
        min(competencia) as primeira_competencia,
        max(competencia) as ultima_competencia,
        count(*) as notas,
        count(distinct documento_fornecedor) as fornecedores,
        sum(valor_liquido) as valor_total,

        coalesce(sum(valor_liquido) filter (where fornecedor_em_foco), 0) as valor_em_foco,
        count(distinct documento_fornecedor) filter (where fornecedor_em_foco) as fornecedores_em_foco,
        count(*) filter (where sinal_cnae_incompativel) as notas_cnae_incompativel,
        count(*) filter (where sinal_nota_repetida) as notas_repetidas,
        count(*) filter (where sinal_fim_de_semana_ou_feriado) as notas_fim_de_semana
    from notas
    group by 1
),

completo as (
    select
        d.*,
        d.valor_em_foco / d.valor_total as parte_gasto_em_foco,
        u.meses_com_despesa,
        u.gasto_medio_mensal,
        u.mediana_uf,
        u.razao_mediana_uf,
        u.percentil_na_uf,
        u.sinal_acima_pares_uf
    from deputados as d
    left join {{ ref('int_deputados_comparados_uf') }} as u using (deputado_id)
)

select
    *,
    -- Só entra no ranking quem tem meses suficientes para a comparação (mesmo corte do sinal 5)
    -- e alguma parte em foco; os outros ficam com posição nula.
    case
        when coalesce(meses_com_despesa, 0) >= {{ var('sinal_pares_uf_meses_minimos') }} and valor_em_foco > 0
            then row_number() over (
                partition by coalesce(meses_com_despesa, 0) >= {{ var('sinal_pares_uf_meses_minimos') }} and valor_em_foco > 0
                order by parte_gasto_em_foco desc, valor_em_foco desc, deputado_id
            )
    end as posicao_ranking
from completo
