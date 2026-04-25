%{
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

#include "ast.h"

extern int   yylineno;
extern FILE *yyin;
int  yylex (void);
void yyerror(const char *s);

/* Déclarations pour le mode REPL */
typedef struct yy_buffer_state *YY_BUFFER_STATE;
extern YY_BUFFER_STATE yy_scan_string(const char *);
extern void yy_delete_buffer(YY_BUFFER_STATE);

/* Table des symboles globale */
Symbole *table_symboles = NULL;

/* Recherche un symbole par son nom */
Symbole* rechercher_symbole(const char *nom) {
    Symbole *s = table_symboles;
    while (s) {
        if (strcmp(s->nom, nom) == 0)
            return s;
        s = s->suivant;
    }
    return NULL;
}

/* Affecte une valeur à une variable (crée l'entrée si nécessaire) */
void set_variable(const char *nom, double valeur) {
    Symbole *s = rechercher_symbole(nom);
    if (s) {
        s->valeur = valeur;
        s->initialisee = 1;
    } else {
        s = malloc(sizeof(Symbole));
        s->nom = strdup(nom);
        s->valeur = valeur;
        s->initialisee = 1;
        s->suivant = table_symboles;
        table_symboles = s;
    }
}

/* Récupère la valeur d'une variable. Erreur si non déclarée ou non initialisée. */
double get_variable(const char *nom) {
    Symbole *s = rechercher_symbole(nom);
    if (!s) {
        fprintf(stderr, "Erreur ligne %d : variable '%s' non declaree\n", yylineno, nom);
        return 0.0;
    }
    if (!s->initialisee) {
        fprintf(stderr, "Erreur ligne %d : variable '%s' utilisee avant initialisation\n", yylineno, nom);
        return 0.0;
    }
    return s->valeur;
}

/* Libère toute la table des symboles */
void liberer_table_symboles(void) {
    Symbole *s = table_symboles;
    while (s) {
        Symbole *tmp = s;
        s = s->suivant;
        free(tmp->nom);
        free(tmp);
    }
    table_symboles = NULL;
}

Node *racine = NULL;
%}

%error-verbose
%expect 1

%union {
    double      reel;
    char       *chaine;
    Expression *expr;
    Node       *node;
}

%token <reel>   NOMBRE
%token <chaine> IDENT

%token SI ALORS SINON FINSI
%token TANTQUE FAIRE FINTANTQUE
%token POUR TO PAS FINPOUR
%token AFFICHER LIRE
%token INFEGAL SUPEGAL EGALEGAL DIFF ET OU NON

%type <expr> expression condition
%type <node> instruction liste_instructions bloc

%left  OU
%left  ET
%right NON
%left  EGALEGAL DIFF
%left  '<' '>' INFEGAL SUPEGAL
%left  '+' '-'
%left  '*' '/'
%right UMOINS

%%

input:
    liste_instructions { racine = $1; }
    ;

liste_instructions:
    instruction {
        $$ = $1;
    }
    | liste_instructions instruction {
        if ($1 == NULL) $$ = $2;
        else {
            Node *tmp = $1;
            while (tmp->suivant) tmp = tmp->suivant;
            tmp->suivant = $2;
            $$ = $1;
        }
    }
    ;

instruction:
    expression ';' {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_EXPRESSION;
        n->expr_affiche = $1;
        n->suivant = NULL;
        $$ = n;
    }
    | AFFICHER '(' expression ')' ';' {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_AFFICHAGE;
        n->expr_affiche = $3;
        n->suivant = NULL;
        $$ = n;
    }
    | LIRE '(' IDENT ')' ';' {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_LIRE;
        n->var_lire = strdup($3);
        n->suivant = NULL;
        free($3);
        $$ = n;
    }
    | IDENT '=' expression ';' {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_AFFECTATION;
        n->var_affect = strdup($1);
        n->expr_affect = $3;
        n->suivant = NULL;
        free($1);
        $$ = n;
    }
    | bloc { $$ = $1; }
    | SI condition ALORS instruction SINON instruction FINSI {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_SI;
        n->cond_si = $2;
        n->alors_si = $4;
        n->sinon_si = $6;
        n->suivant = NULL;
        $$ = n;
    }
    | SI condition ALORS instruction FINSI {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_SI;
        n->cond_si = $2;
        n->alors_si = $4;
        n->sinon_si = NULL;
        n->suivant = NULL;
        $$ = n;
    }
    | TANTQUE condition FAIRE instruction FINTANTQUE {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_TANTQUE;
        n->cond_tantque = $2;
        n->corps_tantque = $4;
        n->suivant = NULL;
        $$ = n;
    }
    | POUR IDENT '=' expression TO expression FAIRE instruction FINPOUR {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_POUR;
        n->var_pour = strdup($2);
        n->debut_pour = $4;
        n->fin_pour   = $6;
        n->pas_pour   = NULL;
        n->corps_pour = $8;
        n->suivant    = NULL;
        free($2);
        $$ = n;
    }
    | POUR IDENT '=' expression TO expression PAS expression FAIRE instruction FINPOUR {
        Node *n = malloc(sizeof(Node));
        n->type = NODE_POUR;
        n->var_pour = strdup($2);
        n->debut_pour = $4;
        n->fin_pour   = $6;
        n->pas_pour   = $8;
        n->corps_pour = $10;
        n->suivant    = NULL;
        free($2);
        $$ = n;
    }
    | error ';' { $$ = NULL; }
    ;

bloc:
    '{' liste_instructions '}' { $$ = $2; }
    ;

expression:
    NOMBRE { $$ = creer_nombre($1); }
    | IDENT {
        $$ = creer_variable($1);
        free($1);
    }
    | expression '+' expression { $$ = creer_operation('+', $1, $3); }
    | expression '-' expression { $$ = creer_operation('-', $1, $3); }
    | expression '*' expression { $$ = creer_operation('*', $1, $3); }
    | expression '/' expression { $$ = creer_operation('/', $1, $3); }
    | '-' expression %prec UMOINS { $$ = creer_operation(UMOINS, $2, NULL); }
    | '(' expression ')'          { $$ = $2; }
    ;

condition:
    expression { $$ = $1; }
    | expression EGALEGAL expression { $$ = creer_operation(EGALEGAL, $1, $3); }
    | expression DIFF     expression { $$ = creer_operation(DIFF,     $1, $3); }
    | expression '<'      expression { $$ = creer_operation('<',      $1, $3); }
    | expression '>'      expression { $$ = creer_operation('>',      $1, $3); }
    | expression INFEGAL  expression { $$ = creer_operation(INFEGAL,  $1, $3); }
    | expression SUPEGAL  expression { $$ = creer_operation(SUPEGAL,  $1, $3); }
    | condition  ET       condition  { $$ = creer_operation(ET,       $1, $3); }
    | condition  OU       condition  { $$ = creer_operation(OU,       $1, $3); }
    | NON condition                  { $$ = creer_operation(NON,      $2, NULL); }
    | '(' condition ')'              { $$ = $2; }
    ;

%%

/* ----- Création d'expressions ----- */
Expression *creer_nombre(double v) {
    Expression *e = malloc(sizeof(Expression));
    e->type = 0;
    e->valeur = v;
    e->var_name = NULL;
    e->gauche = e->droite = NULL;
    return e;
}

Expression *creer_variable(char *nom) {
    Expression *e = malloc(sizeof(Expression));
    e->type = 1;
    e->var_name = strdup(nom);
    e->gauche = e->droite = NULL;
    return e;
}

Expression *creer_operation(int op, Expression *g, Expression *d) {
    Expression *e = malloc(sizeof(Expression));
    e->type = 2;
    e->operateur = op;
    e->gauche = g;
    e->droite = d;
    e->var_name = NULL;
    return e;
}

/* ----- Évaluation d'une expression ----- */
double evaluer_expression(Expression *e) {
    if (!e) return 0.0;
    switch (e->type) {
        case 0: return e->valeur;
        case 1: return get_variable(e->var_name);
        case 2: {
            double g = evaluer_expression(e->gauche);
            double d = evaluer_expression(e->droite);
            switch (e->operateur) {
                case '+':      return g + d;
                case '-':      return g - d;
                case '*':      return g * d;
                case '/':
                    if (d == 0.0) { fprintf(stderr, "Erreur : division par zero\n"); return 0.0; }
                    return g / d;
                case UMOINS:   return -g;
                case EGALEGAL: return (g == d) ? 1.0 : 0.0;
                case DIFF:     return (g != d) ? 1.0 : 0.0;
                case '<':      return (g <  d) ? 1.0 : 0.0;
                case '>':      return (g >  d) ? 1.0 : 0.0;
                case INFEGAL:  return (g <= d) ? 1.0 : 0.0;
                case SUPEGAL:  return (g >= d) ? 1.0 : 0.0;
                case ET:       return (g && d) ? 1.0 : 0.0;
                case OU:       return (g || d) ? 1.0 : 0.0;
                case NON:      return (!g)     ? 1.0 : 0.0;
                default:       return 0.0;
            }
        }
    }
    return 0.0;
}

/* ----- Exécution de l'AST ----- */
void executer_programme(Node *n) {
    while (n) {
        switch (n->type) {
            case NODE_EXPRESSION:
                printf("= %g\n", evaluer_expression(n->expr_affiche));
                fflush(stdout);
                break;
            case NODE_AFFICHAGE:
                printf("%g\n", evaluer_expression(n->expr_affiche));
                fflush(stdout);
                break;
            case NODE_AFFECTATION:
                set_variable(n->var_affect, evaluer_expression(n->expr_affect));
                break;
            case NODE_LIRE: {
                double val;
                printf("Entrez la valeur de %s : ", n->var_lire);
                fflush(stdout);
                scanf("%lf", &val);
                int c; while ((c = getchar()) != '\n' && c != EOF);
                set_variable(n->var_lire, val);
                break;
            }
            case NODE_SI:
                if (evaluer_expression(n->cond_si))
                    executer_programme(n->alors_si);
                else if (n->sinon_si)
                    executer_programme(n->sinon_si);
                break;
            case NODE_TANTQUE:
                while (evaluer_expression(n->cond_tantque))
                    executer_programme(n->corps_tantque);
                break;
            case NODE_POUR: {
                double debut = evaluer_expression(n->debut_pour);
                double fin   = evaluer_expression(n->fin_pour);
                double pas   = n->pas_pour ? evaluer_expression(n->pas_pour) : 1.0;
                char *var    = n->var_pour;
                if (pas == 0.0) { fprintf(stderr, "Erreur : pas nul\n"); break; }
                for (set_variable(var, debut);
                     pas > 0 ? get_variable(var) <= fin : get_variable(var) >= fin;
                     set_variable(var, get_variable(var) + pas))
                {
                    executer_programme(n->corps_pour);
                }
                break;
            }
        }
        n = n->suivant;
    }
}

/* ----- Libération mémoire ----- */
void liberer_expression(Expression *e) {
    if (!e) return;
    if (e->var_name) free(e->var_name);
    liberer_expression(e->gauche);
    liberer_expression(e->droite);
    free(e);
}

void liberer_ast(Node *n) {
    while (n) {
        Node *tmp = n;
        switch (n->type) {
            case NODE_EXPRESSION:
            case NODE_AFFICHAGE:
                liberer_expression(n->expr_affiche);
                break;
            case NODE_AFFECTATION:
                free(n->var_affect);
                liberer_expression(n->expr_affect);
                break;
            case NODE_LIRE:
                free(n->var_lire);
                break;
            case NODE_SI:
                liberer_expression(n->cond_si);
                liberer_ast(n->alors_si);
                liberer_ast(n->sinon_si);
                break;
            case NODE_TANTQUE:
                liberer_expression(n->cond_tantque);
                liberer_ast(n->corps_tantque);
                break;
            case NODE_POUR:
                free(n->var_pour);
                liberer_expression(n->debut_pour);
                liberer_expression(n->fin_pour);
                if (n->pas_pour) liberer_expression(n->pas_pour);
                liberer_ast(n->corps_pour);
                break;
        }
        n = n->suivant;
        free(tmp);
    }
}

void yyerror(const char *s) {
    fprintf(stderr, "Erreur syntaxique ligne %d : %s\n", yylineno, s);
}

int main(int argc, char *argv[]) {
    if (argc > 1) {
        yyin = fopen(argv[1], "r");
        if (!yyin) { perror(argv[1]); return 1; }
        printf("Execution du fichier %s\n", argv[1]);
        if (yyparse() == 0 && racine)
            executer_programme(racine);
        liberer_ast(racine);
        liberer_table_symboles();
        fclose(yyin);
    } else {
        printf("MiniLang Interpreter (mode interactif)\n");
        printf("Tapez une instruction par ligne. Tapez 'quit' pour quitter.\n");
        char ligne[1024];
        while (1) {
            printf(">>> ");
            fflush(stdout);
            if (!fgets(ligne, sizeof(ligne), stdin)) break;
            if (strcmp(ligne, "quit\n") == 0 || strcmp(ligne, "quit\r\n") == 0) break;
            if (ligne[0] == '\n') continue;
            
            YY_BUFFER_STATE buf = yy_scan_string(ligne);
            racine = NULL;
            if (yyparse() == 0 && racine) {
                executer_programme(racine);
                liberer_ast(racine);
            }
            yy_delete_buffer(buf);
        }
        liberer_table_symboles();
    }
    return 0;
}