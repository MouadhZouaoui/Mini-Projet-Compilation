#ifndef AST_H
#define AST_H

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>

/* ---------- Table des symboles (liste chaînée) ---------- */
typedef struct Symbole {
    char *nom;
    double valeur;
    int initialisee;          // 0 = non initialisé, 1 = initialisé
    struct Symbole *suivant;
} Symbole;

extern Symbole *table_symboles;

/* Fonctions de gestion de la table */
Symbole* rechercher_symbole(const char *nom);
void     set_variable(const char *nom, double valeur);
double   get_variable(const char *nom);
void     liberer_table_symboles(void);

/* ---------- Expression (arbre binaire) ---------- */
typedef struct Expression {
    int type;               // 0: nombre, 1: variable, 2: opération
    double valeur;          // pour type 0
    char *var_name;         // pour type 1 (nom de la variable)
    int operateur;          // pour type 2
    struct Expression *gauche;
    struct Expression *droite;
} Expression;

/* ---------- Nœud d'instruction ---------- */
typedef enum {
    NODE_EXPRESSION,
    NODE_AFFICHAGE,
    NODE_AFFECTATION,
    NODE_SI,
    NODE_TANTQUE,
    NODE_POUR,
    NODE_LIRE
} NodeType;

typedef struct Node {
    NodeType type;
    // Affectation
    char *var_affect;
    Expression *expr_affect;
    // Affichage / Expression simple
    Expression *expr_affiche;
    // LIRE
    char *var_lire;
    // SI
    Expression *cond_si;
    struct Node *alors_si;
    struct Node *sinon_si;
    // TANTQUE
    Expression *cond_tantque;
    struct Node *corps_tantque;
    // POUR
    char *var_pour;
    Expression *debut_pour;
    Expression *fin_pour;
    Expression *pas_pour;
    struct Node *corps_pour;
    // Chaînage
    struct Node *suivant;
} Node;

/* Prototypes pour les expressions */
Expression *creer_nombre(double v);
Expression *creer_variable(char *nom);
Expression *creer_operation(int op, Expression *g, Expression *d);
double      evaluer_expression(Expression *e);
void        liberer_expression(Expression *e);

/* Prototypes pour l'AST */
void executer_programme(Node *n);
void liberer_ast(Node *n);

#endif