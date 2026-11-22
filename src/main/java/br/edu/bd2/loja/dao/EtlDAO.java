package br.edu.bd2.loja.dao;

import java.util.List;

public class EtlDAO extends GenericDAO<Object, Long> {

    public EtlDAO() {
        super(Object.class);
    }

    public String executar() {
        return executarEmTransacao(em -> (String) em.createNativeQuery("SELECT dw.executar_etl()").getSingleResult());
    }

    @SuppressWarnings("unchecked")
    public List<Object[]> logUltimaExecucao() {
        return executarSemTransacao(em -> em.createNativeQuery(
                "SELECT etapa, tabela, linhas_antes, linhas_depois FROM dw.vw_log_ultima_execucao").getResultList());
    }
}
