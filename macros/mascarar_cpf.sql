{#-
    Mascara CPF escrito dentro de um texto, no padrão dos portais do governo: 123.456.789-00
    vira ***.456.789-**. Razão social e nome de MEI antigo trazem o CPF do dono no próprio nome.
    Só sequências de 11 dígitos isoladas (com ou sem pontuação); um CNPJ (14 dígitos) não casa.
-#}
{% macro mascarar_cpf(coluna) -%}
    regexp_replace(
        {{ coluna }},
        '(^|[^0-9])[0-9]{3}\.?([0-9]{3})\.?([0-9]{3})-?[0-9]{2}([^0-9]|$)',
        '\1***.\2.\3-**\4',
        'g'
    )
{%- endmacro %}
