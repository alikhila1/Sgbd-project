CREATE TABLE articles(refart CHAR(4) PRIMARY KEY, 
designation VARCHAR2(30) NOT NULL, 
prix NUMBER(8,2) NOT NULL, 
codetva NUMBER(1) NOT NULL, 
categorie CHAR(10), 
qtestk NUMBER(5) NOT NULL);






CREATE TABLE clients(noclt NUMBER(4) CONSTRAINT clients_pk PRIMARY KEY, 
nomclt    VARCHAR2(30) NOT NULL, 
prenomclt VARCHAR2(30) NULL, 
adrclt VARCHAR2(60) NOT NULL, 
code_postal NUMBER(5) NOT NULL,
villeclt CHAR(30) NOT NULL,
telclt NUMBER(8) NOT NULL,
CONSTRAINT clients_code_postal_ck CHECK (code_postal BETWEEN 1000 AND 99999));




CREATE TABLE commandes(nocde NUMBER(6), 
noclt   NUMBER(4) NOT NULL, 
datecde DATE NOT NULL, 
etatcde CHAR(2) NOT NULL, 
CONSTRAINT pk_commandes PRIMARY KEY (nocde), 
CONSTRAINT fk_commandes_clients FOREIGN KEY(noclt) REFERENCES clients(noclt), 
CONSTRAINT ck_commandes_etat CHECK (etatcde IN ('EC','PR','LI','SO','AN','AL')));

--EC:en cours; PR : prête ; LI: Livrée ; SO: soldée, AN: Annulée Avant livraison, AL: Annulée en cours de livraison.




CREATE TABLE ligcdes(nocde NUMBER(6),
 nolig NUMBER(2),
refart CHAR(4) NOT NULL, 
qtecde NUMBER(5) NOT NULL, 
CONSTRAINT ck_ligcdes_nolig CHECK(nolig>0), 
CONSTRAINT fk_ligcdes_commandes FOREIGN KEY(nocde) REFERENCES commandes(nocde), 
CONSTRAINT fk_ligcdes_articles FOREIGN KEY(refart) REFERENCES articles(refart), 
CONSTRAINT pk_ligcdes PRIMARY KEY(nocde, nolig));


CREATE TABLE LivraisonCom(nocde NUMBER(6) NOT NULL, 
dateliv DATE NOT NULL,
livreur  NUMBER(6) NOT NULL, 
modepay CHAR(10) NOT NULL, 
etatcdel CHAR(2) NOT NULL, 
CONSTRAINT fk_Livraison_com FOREIGN KEY (nocde)REFERENCES commandes(nocde),
CONSTRAINT fk_livreur_com FOREIGN KEY(livreur) REFERENCES personnel(idpers),
CONSTRAINT ck_livraison_com CHECK(modepay IN('avant_livraison' , 'apres_livraison')),
CONSTRAINT pk_livraison_com PRIMARY KEY(nocde, dateliv), 
CONSTRAINT ck_livraison_com_etat CHECK (etatcdel IN ('EC','LI','AL')));

--EC:en cours; LI: Livrée ; AL: AnnulléeLiv


CREATE TABLE personnel(idpers NUMBER(4) CONSTRAINT personnel_pk PRIMARY KEY, 
nompers    VARCHAR(30) NOT NULL, 
prenompers VARCHAR(30) NOT NULL, 
adrpers VARCHAR(60) NOT NULL, 
villepers VARCHAR (30) NOT NULL, 
telpers NUMBER(8) NOT NULL,
d_embauche DATE NOT NULL,
login VARCHAR(30) UNIQUE,
motP CHAR(8) NULL,        
codeposte VARCHAR(10) NOT NULL,
CONSTRAINT fk_personnel_poste FOREIGN KEY (codeposte) REFERENCES postes (codeposte));


CREATE TABLE Postes(codeposte VARCHAR(10) CONSTRAINT poste_pk PRIMARY KEY, 
libelle    VARCHAR2(30) NOT NULL, 
indice NUMBER(2) NOT NULL);







--les régles d'intégrité:
--table personnel
ALTER TABLE PERSONNEL
ADD CONSTRAINT LOGIN_NOT_NULL CHECK (LOGIN IS NOT NULL);

ALTER TABLE PERSONNEL
ADD CONSTRAINT MOTP_NOT_NULL CHECK (MOTP IS NOT NULL);

ALTER TABLE PERSONNEL
ADD CONSTRAINT TEL_FORMAT CHECK (REGEXP_LIKE(TELPERS, '^[0-9]{8}$'));
--table articles 


--ALTER TABLE ARTICLES
--ADD CONSTRAINT PRIX_CHECK CHECK (prixV > prixA);
ALTER TABLE ARTICLES
DROP CONSTRAINT PRIX_CHECK;


ALTER TABLE CLIENTS
ADD CONSTRAINT TEL_CL_FORMAT CHECK (REGEXP_LIKE(TELCLT, '^[0-9]{8}$'));
--table commandes 
ALTER TABLE commandes
MODIFY datecde DATE DEFAULT SYSDATE ;

ALTER TABLE COMMANDES
MODIFY ETATCDE DEFAULT 'EC';

--table LIVRAISONCOM
--ALTER TABLE LIVRAISONCOM
--ADD CONSTRAINT ETAL_LIV_CHECK CHECK (ETATCDEL = 'PR');
ALTER TABLE LIVRAISONCOM
DROP CONSTRAINT ETAL_LIV_CHECK;


--PACKAGE GESTION DES ARTICLES

CREATE OR REPLACE PACKAGE gestion_articles AS

PROCEDURE ajouterArticle(
        
        DESIGNATION IN VARCHAR2,
        PRIXA IN NUMBER,
        PRIXV IN NUMBER,
        CODETVA IN NUMBER,
        CATEGORIE IN CHAR,
        QTESTK IN NUMBER
    );
     PROCEDURE SupprimerArticle(REFART IN CHAR);
     
     PROCEDURE ModifierArticle(
        REFART IN CHAR,
        DESIGNATION IN VARCHAR2,
        PRIXA IN NUMBER,
        PRIXV IN NUMBER,
        CODETVA IN NUMBER,
        CATEGORIE IN CHAR
    );
    
    
    FUNCTION ChercherArtCode(REFART IN CHAR)
    RETURN BOOLEAN;
    
    FUNCTION ChercherArtDesign (DESIGNATION IN VARCHAR)
    RETURN BOOLEAN;
   
   FUNCTION ChercherArtCat (CATEGORIE IN CHAR)
    RETURN BOOLEAN;
   
   
   END gestion_articles ;
   
   
-- non exécuté
--PACKAGE GESTION DES commandes



            CREATE OR REPLACE PACKAGE gestion_commandes AS
            
            PROCEDURE ajouterCommande(p_noclt IN clients.noclt%TYPE );
            
            
            PROCEDURE modifierCommande(p_nocde IN commandes.nocde%TYPE ,p_etatcde IN commandes.etatcde%TYPE);
            
            PROCEDURE annulerCommande(p_nocde IN commandes.nocde%TYPE);
            
            --FUNCTION ChercherComEtatliv (nocde IN commandes.nocde%TYPE  )
            --RETURN BOOLEAN;
            
            FUNCTION ChercherComNum (p_nocde IN commandes.nocde%TYPE)
            RETURN commandes%ROWTYPE;
                
            FUNCTION ChercherComClt (p_noclt IN clients.noclt%TYPE)
            RETURN SYS_REFCURSOR;
               
            FUNCTION  ChercherComDate (p_datecde IN commandes.datecde%TYPE)
            RETURN SYS_REFCURSOR;
            
            v_message VARCHAR2(50) := 'Ajout fait avec succés';
            v_message_err VARCHAR2(50) := 'Client n''existe pas';
            
            END gestion_commandes;

--séquence commande  
CREATE SEQUENCE Seq_commande 
START WITH 1;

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

PROCEDURE modifierCommande(p_nocde IN commandes.nocde%TYPE , p_etatcde IN commandes.etatcde%TYPE) IS

    v_current_state Commandes.etatcde%TYPE;
    BEGIN
        SELECT etatcde INTO v_current_state FROM Commandes WHERE nocde = p_nocde;
                                                                                                   
        IF v_current_state IS NULL THEN
            RAISE_APPLICATION_ERROR(-20006, 'Order does not exist.');
        END IF;

        IF v_current_state IN ('EC', 'Pr', 'lI', 'SO') AND p_etatcde IN ('Pr', 'lI', 'SO') THEN
            UPDATE Commandes SET etatcde = p_etatcde WHERE nocde = p_nocde;

            COMMIT;                                                                                                
        ELSIF v_current_state = 'EC' AND p_etatcde = 'AN' THEN
            UPDATE Commandes SET etatcde = 'AN' WHERE nocde = p_nocde;

            COMMIT;
        ELSIF v_current_state = 'EC' AND p_etatcde IN ('PR', 'AN') THEN
            UPDATE Commandes SET etatcde = p_etatcde WHERE nocde = p_nocde;                                     

            COMMIT;
        ELSIF v_current_state = 'EC' AND p_etatcde = 'AL' THEN
            UPDATE Commandes SET etatcde = p_etatcde WHERE nocde = p_nocde;
                                                                                                                
            COMMIT;
        ELSE
            RAISE_APPLICATION_ERROR(-20020, 'Invalid order state transition.');
        END IF;
    
END modifierCommande;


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


CREATE OR REPLACE PACKAGE gestionLivraison IS

  PROCEDURE ajouterNouvelleLivraison(
    p_nocde IN NUMBER,
    p_dateliv IN DATE,
    p_livreur IN NUMBER
  );

  PROCEDURE annulerLivraison(
    p_nocde IN NUMBER,
    p_dateliv IN DATE
  );

  PROCEDURE modifierLivraison(
    p_nocde IN NUMBER,
    p_dateliv IN DATE,
    p_new_dateliv IN DATE,
    p_new_livreur IN NUMBER
  );

  FUNCTION chercherLivraison(
    p_nocde IN NUMBER DEFAULT NULL,
    p_livreur IN NUMBER DEFAULT NULL,
    p_ville IN VARCHAR2 DEFAULT NULL,
    p_date IN DATE DEFAULT NULL
  ) RETURN VARCHAR2;

END gestionLivraison;


-- INSERT TABLE CLIENTS 
INSERT INTO clients VALUES (1, 'Doe', 'John', '123 Main St', 12345, 'CityA', 98765432);
INSERT INTO clients VALUES (2, 'Smith', 'Jane', '456 Oak St', 54321, 'CityB', 87654321);
INSERT INTO clients VALUES (3, 'Johnson', 'Bob', '789 Pine St', 67890, 'CityC', 76543210);


select * from commandes;
select * from clients;

SET SERVEROUTPUT ON;

DECLARE
v_commande commandes%ROWTYPE;
BEGIN
    gestion_commandes.ajouterCommande(1);
    --gestion_commandes.modifierCommande(4,'PR');
    --gestion_commandes.annulerCommande(3);
    
    -- DBMS_OUTPUT.PUT_LINE('infooo' || v_commande.etatcde);   
    -- := gestion_commandes.ChercherComNum(1);
    --DBMS_OUTPUT.PUT_LINE('infooo ' || v_commande.etatcde);   
END;
