CREATE OR REPLACE PACKAGE messages AS
 
     v_message VARCHAR2(50) := 'Ajout fait avec succes';
     v_message_err VARCHAR2(50) := 'Client n''existe pas';
      ajoutArt_message VARCHAR2(50) := 'Ajout fait avec succes';
     ajoutArt_err_message VARCHAR2(50) := 'Article existe deja !';
     suppArt_logi_message VARCHAR2(50) := 'Suppression logique de l''article effectu e';
     suppArt_phy_message VARCHAR2(50) := 'Suppression physique de l''article effectu e';
     updateArt_msg VARCHAR2(50) := 'Article updated !';
     errPrixArt_msg VARCHAR2(50) := 'Article doit avoir le prix de vente sup au prix achat !';

END messages ;
/



CREATE OR REPLACE PACKAGE gestion_articles AS

PROCEDURE ajouterArticle(
        
        p_DESIGNATION IN articles.designation%TYPE ,
        p_PRIXA IN articles.prixa%TYPE,
        p_PRIXV IN articles.prixv%TYPE,
        p_CODETVA IN articles.codetva%TYPE,
        p_CATEGORIE IN articles.categorie%TYPE,
        p_QTESTK IN articles.qtestk%TYPE
    );
    
     PROCEDURE SupprimerArticle(REFART IN articles.refart%TYPE);
     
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
   
   
   END gestion_articles ;
   /
   
CREATE SEQUENCE Seq_art
START WITH 1;  

--ajout de colone supprime dans la table articles
    ALTER TABLE articles ADD supprime NUMBER(1) ;
    
    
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
    
    INSERT INTO articles VALUES('A', p_DESIGNATION, p_PRIXA, p_PRIXV,p_CODETVA,p_CATEGORIE,p_QTESTK,0);
    
    DBMS_OUTPUT.PUT_LINE(messages.ajoutArt_message);
    COMMIT;
    EXCEPTION 
        WHEN ERROR_ART THEN                                                         
        DBMS_OUTPUT.PUT_LINE(messages.ajoutArt_err_message);
END ajouterArticle;


    
PROCEDURE SupprimerArticle(REFART IN articles.refart%TYPE) IS

 articleComandee NUMBER;
 
BEGIN
    SELECT COUNT(*)
    INTO articleComandee
    FROM commandes
    WHERE refart = p_refart; 

    IF articleComandee > 0 THEN
        UPDATE articles
        SET supprime = 1
        WHERE REFART = p_refart;
        
        COMMIT;
        DBMS_OUTPUT.PUT_LINE(messages.suppArt_logi_message);
    ELSE
        DELETE FROM articles
        WHERE REFART = p_refart;
        
        COMMIT; 
        DBMS_OUTPUT.PUT_LINE(messages.suppArt_phy_message);
    END IF;
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('Erreur lors de la suppression de l''article : ' || SQLERRM);
        ROLLBACK; 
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
 IF (PRIXV > PRIXA) THEN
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
 IF (PRIXV > PRIXA) THEN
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

END gestion_articles ;
/