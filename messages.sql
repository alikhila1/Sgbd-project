-----------------------------------------------------------------------------------------------
------------------------------- CREATION PACKAGE MESSAGES -------------------------------------
-----------------------------------------------------------------------------------------------

CREATE OR REPLACE PACKAGE messages AS
 
     v_message VARCHAR2(50) := 'Ajout fait avec succes';
     v_message_err VARCHAR2(50) := 'Client n''existe pas';
     ajoutArt_message VARCHAR2(50) := 'Ajout fait avec succes';
     ajoutArt_err_message VARCHAR2(50) := 'Article existe deja !';
     suppArt_logi_message VARCHAR2(50) := 'Suppression logique de l''article effectue';
     suppArt_phy_message VARCHAR2(50) := 'Suppression physique de l''article effectue';
     updateArt_msg VARCHAR2(50) := 'Article updated !';
     errPrixArt_msg VARCHAR2(50) := 'Article doit avoir le prix de vente sup au prix achat !';

END messages ;
/