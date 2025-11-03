CREATE TABLE HCommandesAnnulees (
    nocde NUMBER,
    numclt NUMBER,
    nbrart NUMBER,
    montantc NUMBER,
    datecde DATE,
    dateAnnulation DATE,
    code_postal VARCHAR2(10),
    AvantLiv VARCHAR2(20)
);


CREATE OR REPLACE PACKAGE GestionLivraisons AS
    PROCEDURE AjouterLivraison(
        p_nocde IN NUMBER,
        p_dateliv IN DATE,
        p_livreur IN NUMBER,
        p_modepay IN VARCHAR2,
        p_etaliv IN VARCHAR2
    );

    PROCEDURE SupprimerLivraison(p_nocde IN NUMBER, p_dateliv IN DATE);

    PROCEDURE ModifierLivraison(
        p_nocde IN NUMBER,
        p_dateliv IN DATE,
        p_nouvelle_dateliv IN DATE,
        p_nouveau_livreur IN NUMBER
    );

    FUNCTION ChercherLivraison(
        p_nocde IN NUMBER DEFAULT NULL,
        p_livreur IN NUMBER DEFAULT NULL,
        p_villeclt IN VARCHAR2 DEFAULT NULL,
        p_dateliv IN DATE DEFAULT NULL
    ) RETURN SYS_REFCURSOR;
END GestionLivraisons;
/
-------------------------------------------------------
CREATE OR REPLACE PACKAGE BODY GestionLivraisons AS
    PROCEDURE AjouterLivraison(
        p_nocde IN NUMBER,
        p_dateliv IN DATE,
        p_livreur IN NUMBER,
        p_modepay IN VARCHAR2,
        p_etaliv IN VARCHAR2
    ) IS
    v_count_livraison NUMBER;
    v_ville_livreur NUMBER;
    BEGIN
    SELECT COUNT( l.LIVREUR) , c.CODE_POSTAL  INTO v_count_livraison, v_ville_livreur
    FROM LivraisonCom l
    JOIN Commandes c ON l.NOCDE = c.NOCDE
    WHERE l.LIVREUR = p_livreur
    AND TRUNC(l.DateLiv) = TRUNC(p_dateliv)
    GROUP BY c.CODE_POSTAL;

    IF v_count_livraison >= 15 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Le livreur a atteint son max de livraisons');
    END IF;

    
    --IF (TO_NUMBER(TO_CHAR(SYSDATE, 'HH24')) >= 9 AND TO_NUMBER(TO_CHAR(SYSDATE, 'HH24')) < 14) THEN
       -- IF (TO_NUMBER(TO_CHAR(p_dateliv, 'HH24')) <> TO_NUMBER(TO_CHAR(SYSDATE, 'HH24'))) THEN
           -- RAISE_APPLICATION_ERROR(-20002, 'La modification de la livraison doit se faire avant 9h pour les livraisons du matin ou avant 14h pour les livraisons de l''après-midi.');
       -- END IF;
    --END IF;

    INSERT INTO LivraisonCom (NoCde, DateLiv, Livreur, ModePay, EtaLiv)
    VALUES (p_nocde, p_dateliv, p_livreur, p_modepay, p_etaliv);

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Livraison ajoutée avec succès.');

END AjouterLivraison;

    PROCEDURE SupprimerLivraison(p_nocde IN NUMBER, p_dateliv IN DATE) IS
    BEGIN
    UPDATE Commandes
    SET ETATCDE = 'AN'
    WHERE NOCDE = p_nocde;

    INSERT INTO HCommandesAnnulees (NOCDE, AVANTLIV)
    VALUES (p_nocde, 'TRUE');

    DELETE FROM LivraisonCom
    WHERE NOCDE = p_nocde
    AND DateLiv = p_dateliv;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Livraison annulée avec succès.');

   
END SupprimerLivraison;

    PROCEDURE ModifierLivraison(
        p_nocde IN NUMBER,
        p_dateliv IN DATE,
        p_nouvelle_dateliv IN DATE,
        p_nouveau_livreur IN NUMBER
    ) IS
    BEGIN
    
    
    
    
        -- Vérification des contraintes de modification
    IF (TO_NUMBER(TO_CHAR(SYSDATE, 'HH24')) >= 9 AND TO_NUMBER(TO_CHAR(SYSDATE, 'HH24')) < 14) THEN
        IF (TO_NUMBER(TO_CHAR(p_nouvelle_dateliv, 'HH24')) <> TO_NUMBER(TO_CHAR(p_dateliv, 'HH24'))) THEN
            RAISE_APPLICATION_ERROR(-20003, 'La modification de la livraison doit se faire avant 9h pour les livraisons du matin ou avant 14h pour les livraisons de l''après-midi.');
        END IF;
    END IF;




    -- Mettre à jour les données de la livraison
    UPDATE LivraisonCom
    SET DateLiv = p_nouvelle_dateliv,
        Livreur = p_nouveau_livreur
    WHERE NOCDE = p_nocde
    AND DateLiv = p_dateliv;

    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Livraison modifiée avec succès.');

END ModifierLivraison;

    FUNCTION ChercherLivraison(
        p_nocde IN NUMBER DEFAULT NULL,
        p_livreur IN NUMBER DEFAULT NULL,
        p_villeclt IN VARCHAR2 DEFAULT NULL,
        p_dateliv IN DATE DEFAULT NULL
    ) RETURN SYS_REFCURSOR IS
        v_cursor SYS_REFCURSOR;
BEGIN
    OPEN v_cursor FOR
        SELECT *
        FROM LivraisonCom lc
        WHERE   (p_nocde IS NULL OR lc.NOCDE = p_nocde)
            AND (p_livreur IS NULL OR lc.Livreur = p_livreur)
            AND (p_ville IS NULL OR lc.Ville = p_ville)
            AND (p_dateliv IS NULL OR TRUNC(lc.DateLiv) = TRUNC(p_dateliv));

    RETURN v_cursor;
END ChercherLivraison;

END GestionLivraisons;
/
----------------------------------------------------TRIGGER
CREATE OR REPLACE TRIGGER verif_avant_ajout_livraison
BEFORE INSERT ON LivraisonCom
FOR EACH ROW
DECLARE
    v_etat_commande CHAR(2);
BEGIN
    SELECT etatcde
    INTO v_etat_commande
    FROM Commandes
    WHERE NOCDE = :NEW.NOCDE; 
    IF v_etat_commande <> 'PR' THEN
        RAISE_APPLICATION_ERROR(-20004, 'La commande doit être prête à la livraison pour être ajoutée dans livraison à un livreur !');
    END IF;
    
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('pas de commande pret a etre livree !');
        NULL;
END;

CREATE OR REPLACE TRIGGER VerifNombreLivraisons
BEFORE INSERT OR UPDATE ON LivraisonCom
FOR EACH ROW
DECLARE
    livraisons_par_livreur NUMBER;
    territoire_livreur NUMBER;
BEGIN
    SELECT CODEPOSTE
    INTO territoire_livreur
    FROM Personnel
    WHERE IDPERS = :NEW.Livreur;

    SELECT COUNT(*)
    INTO livraisons_par_livreur
    FROM LivraisonCom lc
    JOIN Commandes c ON lc.NOCDE = c.NOCDE
    JOIN Clients cl ON c.NOCLT = cl.NOCLT
    WHERE lc.Livreur = :NEW.Livreur
    AND cl.CODE_POSTAL = territoire_livreur
    --comparer les parties de date (année, mois, jour) n' importe quel heure
    AND TRUNC(lc.DateLiv) = TRUNC(:NEW.DateLiv);

    IF livraisons_par_livreur >= 15 THEN
        RAISE_APPLICATION_ERROR(-20001, 'Le livreur a atteint la limite de livraisons pour cette date et cette zone.');
    END IF;
END VerifNombreLivraisons;

CREATE OR REPLACE TRIGGER verif_avant_suppression_livraison
BEFORE DELETE ON LivraisonCom
FOR EACH ROW
DECLARE
    v_etat_commande CHAR(2);
BEGIN
    SELECT etatcde
    INTO v_etat_commande
    FROM Commandes
    WHERE NOCDE = :OLD.NOCDE; 

    -- si l'état de la commande livrer donc on ne peut pas annuler !
    IF v_etat_commande = 'LI' THEN
        RAISE_APPLICATION_ERROR(-20004, 'Vous ne pouvez pas annuler cette commande !');
    END IF;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('pas de Commande... tout les commande en etat livree !');
        NULL;
END;

CREATE OR REPLACE TRIGGER VerifHeureModification
BEFORE UPDATE ON LivraisonCom
FOR EACH ROW
DECLARE
    v_heure_actuelle NUMBER;
BEGIN
    SELECT TO_NUMBER(TO_CHAR(SYSDATE, 'HH24'))
    INTO v_heure_actuelle
    FROM dual;

    IF (v_heure_actuelle >= 9 AND v_heure_actuelle < 14) THEN
        IF (TO_NUMBER(TO_CHAR(:NEW.DateLiv, 'HH24')) <> TO_NUMBER(TO_CHAR(:OLD.DateLiv, 'HH24'))) THEN
            RAISE_APPLICATION_ERROR(-20002, 'La modification de la livraison doit se faire avant 9h pour les livraisons du matin ou avant 14h pour les livraisons de l''après-midi.');
        END IF;
    END IF;
END VerifHeureModification;



select * from personnel;

INSERT INTO Postes VALUES ('P1', 'Delivery Manager', 1);
INSERT INTO Postes VALUES ('P2', 'Logistics Coordinator', 2);
INSERT INTO Postes VALUES ('P3', 'Customer Service', 3);
INSERT INTO Postes VALUES ('P4', 'Warehouse Supervisor', 4);
INSERT INTO Postes VALUES ('P5', 'Delivery Driver', 5);
INSERT INTO Postes VALUES ('P6', 'IT Support Specialist', 6);
INSERT INTO Postes VALUES ('P7', 'Sales Representative', 7);
INSERT INTO Postes VALUES ('P8', 'Quality Assurance Analyst', 8);
INSERT INTO Postes VALUES ('P9', 'Financial Analyst', 9);
INSERT INTO Postes VALUES ('P10', 'HR Coordinator', 10);


INSERT INTO personnel (idpers, nompers, prenompers, adrpers, villepers, telpers, d_embauche, login, motP, codeposte) VALUES (101, 'Dubois', 'Pierre', '2 Av de la Rép', 'Paris', 21234567, TO_DATE('2020-01-10', 'YYYY-MM-DD'), 'pdubois', 'mdp1', 'P1');
INSERT INTO personnel VALUES (102, 'Lefebvre', 'Sophie', '5 Rue des Fleurs', 'Lyon', 22345678, TO_DATE('2019-05-15', 'YYYY-MM-DD'), 'slefebvre', 'mdp2', 'P2');
INSERT INTO personnel VALUES (103, 'Moreau', 'Jean', '10 Rue du Commerce', 'Bordeaux', 93456789, TO_DATE('2021-09-20', 'YYYY-MM-DD'), 'jmoreau', 'mdp3', 'P3');
INSERT INTO personnel VALUES (104, 'Leroy', 'Isabelle', '15 Rue des Lilas', 'Nancy', 24567890, TO_DATE('2020-03-18', 'YYYY-MM-DD'), 'ileroy', 'mdp4', 'P4');
INSERT INTO personnel VALUES (105, 'Martin', 'Luc', '20 Avenue du Soleil', 'Marseille', 95678901, TO_DATE('2022-02-25', 'YYYY-MM-DD'), 'lmartin', 'mdp5', 'P5');
INSERT INTO personnel VALUES (106, 'Garcia', 'Marie', '25 Rue de la Paix', 'Lille', 56789012, TO_DATE('2018-12-10', 'YYYY-MM-DD'), 'mgarcia', 'mdp6', 'P6');
INSERT INTO personnel VALUES (107, 'Fournier', 'Paul', '30 Avenue des Moulins', 'Toulouse', 97890123, TO_DATE('2019-07-05', 'YYYY-MM-DD'), 'pfournier', 'mdp7', 'P7');
INSERT INTO personnel VALUES (108, 'Girard', 'Catherine', '35 Rue du Pont', 'Strasbourg', 58901234, TO_DATE('2020-11-18', 'YYYY-MM-DD'), 'cgirard', 'mdp8', 'P8');
INSERT INTO personnel VALUES (109, 'Michel', 'Pierre', '40 Rue de la Liberté', 'Rennes', 99012345, TO_DATE('2021-04-22', 'YYYY-MM-DD'), 'pmichel', 'mdp9', 'P9');
INSERT INTO personnel VALUES (110, 'Dupont', 'Marie', '45 Rue des Roses', 'Nantes', 90123456, TO_DATE('2023-01-08', 'YYYY-MM-DD'), 'mdupont', 'mdp10', 'P10');
