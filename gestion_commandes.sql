-----------------------------------------------------------------------------------------------
---------------------- CREATION PACKAGE GESTION_COMMANDES -------------------------------------
-----------------------------------------------------------------------------------------------
 
CREATE OR REPLACE PACKAGE gestion_commandes AS
            
PROCEDURE ajouterCommande(p_noclt IN clients.noclt%TYPE );
            
PROCEDURE modifier_etat_commande( p_nocde IN Commandes.nocde%TYPE , p_nouvel_etat IN Commandes.etatcde%TYPE);

PROCEDURE modifier_quantite_article(p_nocde IN LigCdes.nocde%TYPE, p_refart IN LigCdes.refart%TYPE, p_nouvelle_quantite IN LigCdes.qtecde%TYPE);

            
PROCEDURE annulerCommande(p_nocde IN commandes.nocde%TYPE);
            
FUNCTION ChercherComNum (p_nocde IN commandes.nocde%TYPE)
RETURN commandes%ROWTYPE;
                
FUNCTION ChercherComClt (p_noclt IN clients.noclt%TYPE)
RETURN SYS_REFCURSOR;
               
FUNCTION  ChercherComDate (p_datecde IN commandes.datecde%TYPE)
RETURN SYS_REFCURSOR;
            
v_message VARCHAR2(50) := 'Ajout fait avec succés';
v_message_err VARCHAR2(50) := 'Client n''existe pas';
            
END gestion_commandes;
/

--séquence commande  
CREATE SEQUENCE Seq_commande 
START WITH 1;


-----------------------------------------------------------------------------------------------
---------------------- CREATION BODY PACKAGE GESTION_COMMANDES --------------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE PACKAGE BODY gestion_commandes AS

PROCEDURE ajouterCommande( p_noclt IN clients.noclt%TYPE ) IS

    V_client NUMBER;
    ERROR_CLT EXCEPTION;
    
    BEGIN
    SELECT COUNT(*) INTO V_client
    FROM clients                                     
    WHERE noclt=p_noclt ;
    IF(V_client=0) THEN 
        RAISE ERROR_CLT;
    END IF;
    INSERT INTO commandes VALUES( Seq_commande.NEXTVAL, p_noclt, SYSDATE, 'EC');
    
    DBMS_OUTPUT.PUT_LINE(gestion_commandes.v_message);
    COMMIT;
    EXCEPTION 
        WHEN ERROR_CLT THEN                                                         
        DBMS_OUTPUT.PUT_LINE(gestion_commandes.v_message_err);
END ajouterCommande; 

PROCEDURE modifier_etat_commande(
    p_nocde IN Commandes.nocde%TYPE,
    p_nouvel_etat IN Commandes.etatcde%TYPE
  ) IS
    v_etat_actuel Commandes.etatcde%TYPE;
  BEGIN
    -- Récupération de l'état actuel de la commande
    SELECT etatcde INTO v_etat_actuel FROM Commandes WHERE nocde = p_nocde;
    
    -- Vérification que la transition d'état est permise
    IF (v_etat_actuel = 'EC' AND p_nouvel_etat IN ('PR', 'AN')) OR
       (v_etat_actuel = 'PR' AND p_nouvel_etat IN ('LI', 'AN', 'AL')) OR
       (v_etat_actuel = 'LI' AND p_nouvel_etat = 'SO') THEN
      UPDATE Commandes
      SET etatcde = p_nouvel_etat
      WHERE nocde = p_nocde;
    ELSE
      RAISE_APPLICATION_ERROR(-20020, 'Transition d''état non permise.');
    END IF;
  END modifier_etat_commande;
  
PROCEDURE modifier_quantite_article(
    p_nocde IN LigCdes.nocde%TYPE,
    p_refart IN LigCdes.refart%TYPE,
    p_nouvelle_quantite IN LigCdes.qtecde%TYPE
  ) IS
    v_datecde Commandes.datecde%TYPE;
  BEGIN
    -- Récupération de la date de la commande
    SELECT datecde INTO v_datecde FROM Commandes WHERE nocde = p_nocde;
    
    -- Vérification que la commande a été passée il y a moins de 24 heures
    IF SYSDATE - v_datecde <= 1 THEN
      UPDATE LigCdes
      SET qtecde = p_nouvelle_quantite
      WHERE nocde = p_nocde AND refart = p_refart;
    ELSE
      RAISE_APPLICATION_ERROR(-20021, 'La quantité ne peut être modifiée que 24 heures après la date de la commande.');
    END IF;
END modifier_quantite_article;



PROCEDURE annulerCommande(p_nocde IN commandes.nocde%TYPE   ) IS
v_current_state Commandes.etatcde%TYPE;
    BEGIN
    
        SELECT etatcde INTO v_current_state FROM Commandes WHERE nocde = p_nocde;
        
        IF v_current_state IS NULL THEN
            RAISE_APPLICATION_ERROR(-20007, 'Order does not exist.');
        END IF;

        IF (v_current_state = 'EC') OR (v_current_state = 'PR') THEN
            UPDATE Commandes SET etatcde = 'AN' WHERE nocde = p_nocde;

            COMMIT;
        ELSE
            RAISE_APPLICATION_ERROR(-20008, 'Invalid order cancellation.');
        END IF;
   
END annulerCommande;


FUNCTION ChercherComNum (p_nocde IN commandes.nocde%TYPE  )
RETURN commandes%ROWTYPE IS

    v_commande commandes%ROWTYPE;
BEGIN

    SELECT *
    INTO v_commande
    FROM commandes
    WHERE nocde = p_nocde;
    
    RETURN v_commande;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Aucune commande trouvée pour le numéro ' || p_nocde);
        RETURN NULL;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Erreur lors de la recherche de la commande : ' || SQLERRM);
        RETURN NULL;
END ChercherComNum; 

FUNCTION ChercherComClt (p_noclt   IN clients.noclt%TYPE)
RETURN  SYS_REFCURSOR IS
    
    v_cursor SYS_REFCURSOR;

BEGIN
    OPEN v_cursor FOR
            SELECT nocde, datecde, etatcde
            FROM commandes
            WHERE noclt = p_noclt;
            
    RETURN v_cursor; 
   
END ChercherComClt;

FUNCTION  ChercherComDate (p_datecde IN commandes.datecde%TYPE)
RETURN SYS_REFCURSOR IS
        
        v_cursor SYS_REFCURSOR;

BEGIN
    OPEN v_cursor FOR
        SELECT nocde, noclt, etatcde
        FROM commandes
        WHERE datecde = p_datecde;
    
    RETURN v_cursor;


END ChercherComDate;

END GESTION_COMMANDES;
/

-----------------------------------------------------------------------------------------------
---------------------- INSERTION TABLE CLIENTS ------------------------------------------------
-----------------------------------------------------------------------------------------------

INSERT INTO clients VALUES (1, 'Doe', 'John', '123 Main St', 12345, 'CityA', 98765432);
INSERT INTO clients VALUES (2, 'Smith', 'Jane', '456 Oak St', 54321, 'CityB', 87654321);
INSERT INTO clients VALUES (3, 'Johnson', 'Bob', '789 Pine St', 67890, 'CityC', 76543210);


select * from commandes;
select * from clients;

-----------------------------------------------------------------------------------------------
---------------------------------- TEST GESTION_COMMANDES -------------------------------------
-----------------------------------------------------------------------------------------------

SET SERVEROUTPUT ON;

DECLARE
v_commande commandes%ROWTYPE;
BEGIN
    --gestion_commandes.ajouterCommande(3);
        gestion_commandes.modifier_etat_commande(5,'LI');
    --gestion_commandes.annulerCommande(3);
      
    -- v_commande := gestion_commandes.ChercherComNum(1);
    --DBMS_OUTPUT.PUT_LINE('infooo ' || v_commande.etatcde);   
END;