-- Um fornecedor por linha: cadastro na Receita, quanto recebeu e de quem, sinais e posição no
-- ranking. Base do ranking de fornecedores e do raio-x do fornecedor.
--
-- CPF de fornecedor pessoa física sai mascarado no padrão dos portais do governo
-- (***.456.789-**), no documento e dentro dos nomes (MEI antigo traz o CPF no nome).
-- O painel é público; o CPF completo continua no arquivo da Câmara.
-- documento_fornecedor fica para os joins dentro do dbt e não vai para o painel.

with perfil as (
    select * from {{ ref('int_fornecedores_perfil') }}
),

pontuacao as (
    select * from {{ ref('int_fornecedores_pontuacao') }}
),

-- Nome de quem mais pagou ao fornecedor (deputado ou liderança), para o raio-x.
cotas as (
    select cota_id, arg_max(nome_parlamentar, competencia) as nome_cota
    from {{ ref('stg_camara__despesas') }}
    group by 1
),

subcotas as (
    select distinct subcota_id, subcota from {{ ref('stg_camara__despesas') }}
),

fornecedores as (
    select
        {{ dbt_utils.generate_surrogate_key(['p.documento_fornecedor']) }} as fornecedor_id,
        p.documento_fornecedor,
        case
            when p.tipo_fornecedor = 'PF' then
                '***.' || substr(p.documento_fornecedor, 4, 3) || '.'
                || substr(p.documento_fornecedor, 7, 3) || '-**'
            else
                substr(p.documento_fornecedor, 1, 2) || '.' || substr(p.documento_fornecedor, 3, 3) || '.'
                || substr(p.documento_fornecedor, 6, 3) || '/' || substr(p.documento_fornecedor, 9, 4) || '-'
                || substr(p.documento_fornecedor, 13, 2)
        end as documento_exibicao,
        p.tipo_fornecedor,
        {{ mascarar_cpf('p.nome_fornecedor') }} as nome_fornecedor,
        {{ mascarar_cpf('p.razao_social') }} as razao_social,
        p.cnae_principal,
        p.situacao_cadastral,
        p.data_abertura,
        p.consultado_na_receita,

        p.primeira_nota,
        p.ultima_nota,
        p.notas,
        p.cotas,
        p.valor_total,
        c.nome_cota as cota_principal,
        p.parte_cota_principal,
        s.subcota as subcota_principal,

        p.dias_abertura_ate_primeira_nota,
        x.sinal_empresa_recente,
        x.sinal_fornecedor_exclusivo,
        x.sinal_cnae_incompativel,
        x.sinal_cnae_so_secundario,
        x.parte_valor_nota_repetida,
        x.sinal_nota_repetida,
        x.parte_valor_fim_de_semana,
        x.sinal_fim_de_semana,
        x.pontuacao,
        x.em_foco
    from perfil as p
    inner join pontuacao as x using (documento_fornecedor)
    left join cotas as c on c.cota_id = p.cota_principal_id
    left join subcotas as s on s.subcota_id = p.subcota_principal_id
)

select
    *,
    -- Mais sinais primeiro; no empate, quem recebeu mais.
    row_number() over (order by pontuacao desc, valor_total desc, fornecedor_id) as posicao_ranking
from fornecedores
