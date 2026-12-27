-- V1__init.sql : socle initial WouriFlow (table agence alignée sur 02_Modele_Metier_et_UML_v0.md)
CREATE TABLE agence (
    id         UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
    nom        VARCHAR(150) NOT NULL,
    code_court VARCHAR(20)  NOT NULL,
    parametres JSONB        NOT NULL DEFAULT '{}'::jsonb,
    actif      BOOLEAN      NOT NULL DEFAULT TRUE,
    cree_le    TIMESTAMPTZ  NOT NULL DEFAULT NOW(),
    CONSTRAINT uk_agence_code_court UNIQUE (code_court)
);
