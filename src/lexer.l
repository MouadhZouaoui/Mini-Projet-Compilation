%{
#include "ast.h"
#include "parser.tab.h"
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
%}

%option yylineno
%option noyywrap

chiffre         [0-9]
entier          {chiffre}+
reel            {chiffre}+"."{chiffre}*([eE][+-]?{chiffre}+)?|{chiffre}*"."{chiffre}+([eE][+-]?{chiffre}+)?
identificateur  [a-zA-Z][a-zA-Z0-9_]*

%x COMMENT

%%

"//".*          ;

"/*"            { BEGIN COMMENT; }

<COMMENT>{
    "*/"        { BEGIN 0; }
    [^*\n]+     ;
    "*"         ;
    \n          ;
    <<EOF>>     { fprintf(stderr, "Erreur ligne %d : commentaire non ferme\n", yylineno); BEGIN 0; }
}

"si"            return SI;
"alors"         return ALORS;
"sinon"         return SINON;
"finsi"         return FINSI;
"tantque"       return TANTQUE;
"faire"         return FAIRE;
"fintantque"    return FINTANTQUE;
"pour"          return POUR;
"to"            return TO;
"pas"           return PAS;
"finpour"       return FINPOUR;
"afficher"      return AFFICHER;
"lire"          return LIRE;

"<="            return INFEGAL;
">="            return SUPEGAL;
"=="            return EGALEGAL;
"!="            return DIFF;
"et"            return ET;
"ou"            return OU;
"non"           return NON;

"+"             return '+';
"-"             return '-';
"*"             return '*';
"/"             return '/';
"<"             return '<';
">"             return '>';
"="             return '=';
"("             return '(';
")"             return ')';
"{"             return '{';
"}"             return '}';
";"             return ';';
","             return ',';

{entier}        { yylval.reel = atof(yytext); return NOMBRE; }
{reel}          { yylval.reel = atof(yytext); return NOMBRE; }
{identificateur} { yylval.chaine = strdup(yytext); return IDENT; }

[ \t\r\n]+      ;

.               { fprintf(stderr, "Erreur lexicale ligne %d : caractere inattendu '%s'\n", yylineno, yytext); }

%%