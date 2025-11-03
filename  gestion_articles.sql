-----------------------------------------------------------------------------------------------
----------------------------------- CREATION SQUENCE SEQ_ART ----------------------------------
-----------------------------------------------------------------------------------------------

CREATE SEQUENCE Seq_art
START WITH 1;  

-----------------------------------------------------------------------------------------------
------------------------------------- AJOUT COLONNE SUPPRIME ----------------------------------
-----------------------------------------------------------------------------------------------

ALTER TABLE articles ADD supprime NUMBER(1) ;

-----------------------------------------------------------------------------------------------
--------------------------------- CREATION PACKAGE GESTION_ARTICLES ---------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE PACKAGE gestion_articles AS

PROCEDURE ajouterArticle(
        
        p_DESIGNATION IN articles.designation%TYPE ,
        p_PRIXA IN articles.prixa%TYPE,
        p_PRIXV IN articles.prixv%TYPE,
        p_CODETVA IN articles.codetva%TYPE,
        p_CATEGORIE IN articles.categorie%TYPE,
        p_QTESTK IN articles.qtestk%TYPE
    );
    
     PROCEDURE SupprimerArticle(p_REFART IN articles.refart%TYPE);
     
     PROCEDURE ModifierArticle(
        p_refart IN articles.refart%TYPE,
        p_DESIGNATION IN articles.designation%TYPE,
        p_PRIXA IN articles.prixa%TYPE,
        p_PRIXV IN articles.prixv%TYPE,
        p_CODETVA IN articles.codetva%TYPE,
        p_CATEGORIE IN articles.categorie%TYPE
    );
    
    PROCEDURE ModifierArticleSansCat(
        p_refart IN articles.refart%TYPE,
        p_DESIGNATION IN articles.designation%TYPE,
        p_PRIXA IN articles.prixa%TYPE,
        p_PRIXV IN articles.prixv%TYPE,
        p_CODETVA IN articles.codetva%TYPE
    );
    
    
    FUNCTION ChercherArtCode(p_REFART IN articles.refart%TYPE)
    RETURN articles%ROWTYPE;
    
    FUNCTION ChercherArtDesign (p_DESIGNATION IN articles.designation%TYPE)
    RETURN articles%ROWTYPE;
   
    FUNCTION ChercherArtCat (p_CATEGORIE IN articles.categorie%TYPE)
    RETURN SYS_REFCURSOR;
    
    PROCEDURE Afficher (my_cursor IN SYS_REFCURSOR);
    
   END gestion_articles ;
   /
   
-----------------------------------------------------------------------------------------------
------------------------------ CREATION BODY PACKAGE GESTION_ARTICLES -------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE PACKAGE BODY gestion_articles AS

PROCEDURE ajouterArticle(
        
        p_DESIGNATION IN articles.designation%TYPE ,
        p_PRIXA IN articles.prixa%TYPE,
        p_PRIXV IN articles.prixv%TYPE,
        p_CODETVA IN articles.codetva%TYPE,
        p_CATEGORIE IN articles.categorie%TYPE,
        p_QTESTK IN articles.qtestk%TYPE
    ) IS 
     
    V_article NUMBER;
    ERROR_ART EXCEPTION;
    
    BEGIN
    SELECT COUNT(*) INTO V_article
    FROM articles                                     
    WHERE DESIGNATION=p_DESIGNATION 
    AND CATEGORIE = p_CATEGORIE;
    
    IF V_article <> 0 THEN 
        RAISE ERROR_ART;
    END IF;
    
    INSERT INTO articles VALUES(CONCAT('A',Seq_art.NEXTVAL), p_DESIGNATION, p_PRIXA, p_PRIXV,p_CODETVA,p_CATEGORIE,p_QTESTK,0);
    
    DBMS_OUTPUT.PUT_LINE(messages.ajoutArt_message);
    COMMIT;
    EXCEPTION 
        WHEN ERROR_ART THEN                                                         
        DBMS_OUTPUT.PUT_LINE(messages.ajoutArt_err_message);
END ajouterArticle;


    
PROCEDURE SupprimerArticle(p_REFART IN articles.refart%TYPE) IS

 articleComandee NUMBER;
 
BEGIN
    SELECT COUNT(*) INTO articleComandee
    FROM ligcdes                                     
    WHERE ligcdes.refart=p_REFART;

    IF articleComandee > 0 THEN
        UPDATE articles
        SET supprime = 1
        WHERE REFART = p_REFART;
        
        DBMS_OUTPUT.PUT_LINE(messages.suppArt_logi_message);
        COMMIT;
        
    ELSE
        DELETE FROM articles
        WHERE REFART = p_refart;
        
        DBMS_OUTPUT.PUT_LINE(messages.suppArt_phy_message);
        COMMIT; 
        
    END IF;
END SupprimerArticle;



PROCEDURE ModifierArticle(
        p_refart IN articles.refart%TYPE,
        p_DESIGNATION IN articles.designation%TYPE ,
        p_PRIXA IN articles.prixa%TYPE,
        p_PRIXV IN articles.prixv%TYPE,
        p_CODETVA IN articles.codetva%TYPE,
        p_CATEGORIE IN articles.categorie%TYPE
) IS
    PRIX_Exception EXCEPTION ;
BEGIN
 IF (p_PRIXV > p_PRIXA) THEN
        UPDATE articles
        SET designation = p_DESIGNATION,
            prixA = p_PRIXA,
            prixV = p_PRIXV,
            codetva = p_CODETVA,
            categorie = p_CATEGORIE
        WHERE REFART = p_refart;
        DBMS_OUTPUT.PUT_LINE(messages.updateArt_msg);
 ELSE
    RAISE PRIX_Exception ;
 END IF;
 EXCEPTION   
    WHEN PRIX_Exception THEN
        DBMS_OUTPUT.PUT_LINE(messages.errPrixArt_msg);
END ModifierArticle;


PROCEDURE ModifierArticleSansCat(
        p_refart IN articles.refart%TYPE,
        p_DESIGNATION IN articles.designation%TYPE ,
        p_PRIXA IN articles.prixa%TYPE,
        p_PRIXV IN articles.prixv%TYPE,
        p_CODETVA IN articles.codetva%TYPE
) IS
    PRIX_Exception EXCEPTION ;
BEGIN
 IF (p_PRIXV > p_PRIXA) THEN
        UPDATE articles
        SET designation = p_DESIGNATION,
            prixA = p_PRIXA,
            prixV = p_PRIXV,
            codetva = p_CODETVA
        WHERE REFART = p_refart;
        DBMS_OUTPUT.PUT_LINE(messages.updateArt_msg);
    ELSE
        RAISE PRIX_Exception ;
    END IF;
 EXCEPTION   
    WHEN PRIX_Exception THEN
    DBMS_OUTPUT.PUT_LINE(messages.errPrixArt_msg);
END ModifierArticleSansCat;

FUNCTION ChercherArtCode(p_REFART IN articles.refart%TYPE)
RETURN articles%ROWTYPE IS

    v_article articles%ROWTYPE;
BEGIN

    SELECT *
    INTO v_article
    FROM articles
    WHERE REFART = p_REFART;
    
    RETURN v_article;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Aucune article trouvée pour le numéro ' || p_REFART);
        RETURN NULL;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Erreur lors de la recherche de l article : ' || SQLERRM);
        RETURN NULL;
END ChercherArtCode; 

FUNCTION ChercherArtDesign (p_DESIGNATION IN articles.DESIGNATION%TYPE)
RETURN  articles%ROWTYPE IS

    v_article articles%ROWTYPE;
BEGIN

    SELECT *
    INTO v_article
    FROM articles
    WHERE DESIGNATION = p_DESIGNATION;
    
    RETURN v_article;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        DBMS_OUTPUT.PUT_LINE('Aucune article trouvée pour la DESIGNATION ' || p_DESIGNATION);
        RETURN NULL;
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Erreur lors de la recherche de l article : ' || SQLERRM);
        RETURN NULL;
   
END ChercherArtDesign ;

FUNCTION  ChercherArtCat (p_CATEGORIE IN articles.CATEGORIE%TYPE)
RETURN SYS_REFCURSOR IS
        
        v_cursor SYS_REFCURSOR;

BEGIN
    OPEN v_cursor FOR
        SELECT *
        FROM articles
        WHERE CATEGORIE = p_CATEGORIE;
    
    RETURN v_cursor;

END ChercherArtCat;

PROCEDURE Afficher (my_cursor IN SYS_REFCURSOR) IS
    v_refart articles.refart%TYPE;
    v_designation articles.designation%TYPE;
    v_prixa articles.prixa%TYPE;
    v_prixv articles.prixv%TYPE;
    v_codetva articles.codetva%TYPE;
    v_categorie articles.categorie%TYPE;
    v_qtestk articles.qtestk%TYPE;
    v_supp articles.supprime%TYPE;
BEGIN

    LOOP
        FETCH my_cursor INTO v_refart, v_designation, v_prixa, v_prixv, v_codetva, v_categorie, v_qtestk,v_supp ;
        EXIT WHEN my_cursor%NOTFOUND;

        DBMS_OUTPUT.PUT_LINE(v_refart || ' ' || v_designation || ' ' || v_prixa || ' ' || v_prixv || ' ' || v_codetva || ' ' || v_categorie || ' ' || v_qtestk);
    END LOOP;

    CLOSE my_cursor;
END;

END gestion_articles ;
/

-----------------------------------------------------------------------------------------------
----------------------------------- TRIGGER CHECK PVIXA < PRIXV -------------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER check_prix_insert_update
BEFORE INSERT OR UPDATE OF prixA, prixV ON articles
FOR EACH ROW
BEGIN
  IF :NEW.PRIXA > :NEW.PRIXV THEN
    RAISE_APPLICATION_ERROR(-20001, 'Le prix de vente doit être inférieur au prix d''achat.');
  END IF;
END;
/

-----------------------------------------------------------------------------------------------
----------------------------------- TRIGGER CHECK QTESTK > 0 ----------------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE TRIGGER check_qtestk
BEFORE INSERT ON articles
FOR EACH ROW
BEGIN
  IF :NEW.qtestk < 0 THEN
    RAISE_APPLICATION_ERROR(-20002, 'La valeur de qtestk doit être supérieure à 0.');
  END IF;
END;
/


-----------------------------------------------------------------------------------------------
--------------------------------------- TEST GESTION_ARTICLES ---------------------------------
-----------------------------------------------------------------------------------------------

SET SERVEROUTPUT ON;
select * from articles;


DECLARE
variableA articles%ROWTYPE;
curs SYS_REFCURSOR;
BEGIN
    gestion_articles.ajouterarticle('art6',130,140,1,'o',15);
    --variableA := gestion_articles.ChercherArtCode('A3');
    --DBMS_OUTPUT.PUT_LINE('infooo ' || variableA.refart || ' ' || variableA.prixV );
    --gestion_articles.modifierarticlesanscat('A3','H',170,150,6);
    --gestion_articles.supprimerarticle('A3');  
    --curs :=gestion_articles.ChercherArtCat('t');
    --gestion_articles.afficher(curs);
END;
/


select * from articles;

