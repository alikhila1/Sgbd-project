-----------------------------------------------------------------------------------------------
----------------------- CREATION TABLE HCommandesAnnulees -------------------------------------
-----------------------------------------------------------------------------------------------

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




-----------------------------------------------------------------------------------------------
---------------------- CREATION PACKAGE GESTION_LIVRAISONS ------------------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE PACKAGE gestion_livraisons IS

  -- Procédure pour ajouter une nouvelle livraison
  PROCEDURE ajouter_livraison(
    p_nocde IN LivraisonCom.nocde%TYPE,
    p_dateliv IN LivraisonCom.dateliv%TYPE,
    p_livreur IN LivraisonCom.livreur%TYPE,
    p_modepay IN LivraisonCom.MODEPAY%TYPE,
    p_code_postal IN Clients.code_postal%TYPE
  );
  
  -- Procédure pour annuler une livraison
  PROCEDURE supprimer_livraison(
    p_nocde IN LivraisonCom.nocde%TYPE
  );
  
  -- Procédure pour modifier une livraison
  PROCEDURE modifier_livraison(
    p_nocde IN LivraisonCom.nocde%TYPE,
    p_nouvelle_date IN LivraisonCom.dateliv%TYPE,
    p_nouveau_livreur IN LivraisonCom.livreur%TYPE
  );
  
  -- Fonction pour rechercher des informations sur une livraison
  FUNCTION rechercher_livraison(
    p_criterium IN VARCHAR2,
    p_valeur IN VARCHAR2
  ) RETURN SYS_REFCURSOR;
  
END gestion_livraisons;
/


-----------------------------------------------------------------------------------------------
---------------------- CREATION BODY PACKAGE GESTION_LIVRAISONS -------------------------------
-----------------------------------------------------------------------------------------------


CREATE OR REPLACE PACKAGE BODY gestion_livraisons IS

  PROCEDURE ajouter_livraison(
        p_nocde IN LivraisonCom.nocde%TYPE,
        p_dateliv IN LivraisonCom.dateliv%TYPE,
        p_livreur IN LivraisonCom.livreur%TYPE,
        p_modepay IN LivraisonCom.MODEPAY%TYPE,
        p_code_postal IN Clients.code_postal%TYPE
  ) IS
    v_count NUMBER;
  BEGIN
    -- Vérifier le nombre de livraisons par le livreur pour la journée
    SELECT COUNT(*)
    INTO v_count
    FROM LivraisonCom
    WHERE livreur = p_livreur
      AND TO_CHAR(dateliv, 'YYYY-MM-DD') = TO_CHAR(p_dateliv, 'YYYY-MM-DD')
      AND EXISTS (SELECT 1 FROM Clients WHERE Clients.noclt = (SELECT noclt FROM Commandes WHERE nocde = p_nocde) AND Clients.code_postal = p_code_postal);
      
    IF v_count < 15 THEN
      INSERT INTO livraisoncom (nocde,dateliv,livreur,modepay,ETATCDEL )
      VALUES (p_nocde, p_dateliv, p_livreur,p_modepay,'EC');
    ELSE
      RAISE_APPLICATION_ERROR(-20010, 'Le nombre maximal de livraisons par jour et par ville est atteint.');
    END IF;
  END ajouter_livraison;

  PROCEDURE supprimer_livraison(p_nocde IN LivraisonCom.nocde%TYPE
  ) IS
  BEGIN
    -- Mettre à jour l'état de la commande
    UPDATE Commandes
    SET etatcde = 'AN'
    WHERE nocde = p_nocde;

    -- Ajouter une entrée dans la table historique
    INSERT INTO HCommandesAnnulees(nocde, avantliv)
    VALUES (p_nocde, 'TRUE');
  END supprimer_livraison;

  PROCEDURE modifier_livraison(
    p_nocde IN LivraisonCom.nocde%TYPE,
    p_nouvelle_date IN LivraisonCom.dateliv%TYPE,
    p_nouveau_livreur IN LivraisonCom.livreur%TYPE
  ) IS
    v_hours_diff NUMBER;
  BEGIN
    -- Vérifier si la mise à jour est dans le délai permis
    v_hours_diff := 24 * (SYSDATE - p_nouvelle_date);
    IF v_hours_diff < 9 OR (v_hours_diff >= 14 AND TO_CHAR(SYSDATE, 'HH24') <= '14') THEN
      UPDATE LivraisonCom
      SET dateliv = p_nouvelle_date,
          livreur = p_nouveau_livreur
      WHERE nocde = p_nocde;
    ELSE
      RAISE_APPLICATION_ERROR(-20011, 'La livraison ne peut être mise à jour qu''avant 9h du matin pour les livraisons de la journée en cours ou avant 14h pour les livraisons de l''après midi.');
    END IF;
  END modifier_livraison;

  FUNCTION rechercher_livraison(
    p_criterium IN VARCHAR2,
    p_valeur IN VARCHAR2
  ) RETURN SYS_REFCURSOR IS
    v_cursor SYS_REFCURSOR;
  BEGIN
    IF p_criterium = 'commande' THEN
      OPEN v_cursor FOR
        SELECT * FROM LivraisonCom WHERE nocde = p_valeur;
    ELSIF p_criterium = 'livreur' THEN
      OPEN v_cursor FOR
        SELECT * FROM LivraisonCom WHERE livreur = p_valeur;
    ELSIF p_criterium = 'ville' THEN
      OPEN v_cursor FOR
        SELECT lc.* FROM LivraisonCom lc JOIN Clients c ON c.noclt = (SELECT noclt FROM Commandes WHERE nocde = lc.nocde) WHERE c.code_postal = p_valeur;
    ELSIF p_criterium = 'date' THEN
      OPEN v_cursor FOR
        SELECT * FROM LivraisonCom WHERE dateliv = TO_DATE(p_valeur, 'YYYY-MM-DD');
    END IF;
    RETURN v_cursor;
  END rechercher_livraison;

END gestion_livraisons;
/

-----------------------------------------------------------------------------------------------
----------------------- CREATION TRIGGER trg_check_delivery_limit -----------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_check_delivery_limit
BEFORE INSERT ON LivraisonCom
FOR EACH ROW
DECLARE
  v_delivery_count NUMBER;
BEGIN
  SELECT COUNT(*)
  INTO v_delivery_count
  FROM LivraisonCom lc
  INNER JOIN Commandes c ON lc.nocde = c.nocde
  INNER JOIN Clients cl ON c.noclt = cl.noclt
  WHERE lc.livreur = :NEW.livreur
    AND TO_CHAR(lc.dateliv, 'YYYY-MM-DD') = TO_CHAR(SYSDATE, 'YYYY-MM-DD')
    AND cl.code_postal = (SELECT code_postal FROM Clients WHERE noclt = (SELECT noclt FROM Commandes WHERE nocde = :NEW.nocde));

  IF v_delivery_count >= 15 THEN
    RAISE_APPLICATION_ERROR(-20012, 'A delivery person cannot exceed 15 deliveries per day per city.');
  END IF;
END;

-----------------------------------------------------------------------------------------------
----------------------- CREATION TRIGGER trg_check_update_time --------------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER trg_check_update_time
BEFORE UPDATE ON LivraisonCom
FOR EACH ROW
BEGIN
  IF (TO_CHAR(SYSDATE, 'HH24MI') NOT BETWEEN '0000' AND '0900') AND
     (TO_CHAR(SYSDATE, 'HH24MI') NOT BETWEEN '1400' AND '2359') THEN
    RAISE_APPLICATION_ERROR(-20002, 'Updates must be made before 9 am or after 2 pm.');
  END IF;
END;


-----------------------------------------------------------------------------------------------
------------------------------- TEST PACKAGE GESTION_LIVRAISONS -------------------------------
-----------------------------------------------------------------------------------------------

ALTER TABLE LivraisonCom MODIFY ETATCDEL DEFAULT 'EC';

INSERT INTO personnel (idpers, nompers, prenompers, adrpers, villepers, telpers, d_embauche, login, motP, codeposte)
VALUES (1, 'NomPersonnel', 'PrenomPersonnel', 'AdressePersonnel', 'VillePersonnel', 12345678, TO_DATE('2023-12-09', 'YYYY-MM-DD'), 'LoginPersonnel', 'MotDePa', '1234');



INSERT INTO postes (codeposte, libelle, indice)
VALUES ('1234', 'LibellePoste', 1);

select * from commandes;
select * from clients;
select * from Personnel;
select * from livraisoncom;
select * from HCommandesAnnulees;

SET SERVEROUTPUT ON;

DECLARE
v_commande SYS_REFCURSOR;
BEGIN
    --gestion_livraisons.ajouter_livraison(4,TO_DATE('2023-12-08', 'YYYY-MM-DD'),1,'avant_livraison','1234');
    --gestion_livraisons.modifier_livraison(4,TO_DATE('2023-12-09', 'YYYY-MM-DD'),1);
    --v_commande:=gestion_livraisons.rechercher_livraison('date','2023-12-08');
   gestion_livraisons.supprimer_livraison(4);
END;


