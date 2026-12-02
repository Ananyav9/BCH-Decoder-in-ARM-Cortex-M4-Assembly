#include <stdint.h>
#include "ARMCM4.h"

extern void sendChar(int ch);
extern void printMsg(const int a);
extern int main(void);

extern int message[];
extern int k_val;

typedef struct {
    char decoder_ch;        /* '2' for BCH(15,7), '3' for BCH(15,5) */
    uint32_t k_bits;        /* 7 for BCH(15,7), 5 for BCH(15,5) */
    int msg_bin[7];         /* Binary message bits (0 or 1) */
    const char *input_cmds; /* Error count + error positions fed to readChar() */
} bch_test_case_t;

static const bch_test_case_t test_cases[] = {
    /* BCH (15,7): max 2 errors, 7-bit binary message */
    { '2', 7U, { 1, 0, 1, 1, 0, 0, 1 }, "0"     }, /* Case 1: 0 errors */
    { '2', 7U, { 1, 0, 1, 1, 0, 0, 1 }, "13"    }, /* Case 2: 1 error at pos 3 */
    { '2', 7U, { 0, 1, 1, 0, 1, 0, 1 }, "21F"   }, /* Case 3: 2 errors at pos 1 & 15 */
    { '2', 7U, { 1, 1, 0, 0, 1, 1, 0 }, "3123"  }, /* Case 4: 3 errors -> NOT POSSIBLE */

    /* BCH (15,5): max 3 errors, 5-bit binary message */
    { '3', 5U, { 1, 1, 0, 1, 0, 0, 0 }, "0"     }, /* Case 5: 0 errors */
    { '3', 5U, { 1, 1, 0, 1, 0, 0, 0 }, "15"    }, /* Case 6: 1 error at pos 5 */
    { '3', 5U, { 1, 0, 1, 0, 1, 0, 0 }, "24A"   }, /* Case 7: 2 errors at pos 4 & 10 */
    { '3', 5U, { 0, 1, 1, 0, 1, 0, 0 }, "327D"  }, /* Case 8: 3 errors at pos 2, 7 & 13 */
    { '3', 5U, { 1, 0, 0, 1, 1, 0, 0 }, "41234" }  /* Case 9: 4 errors -> NOT POSSIBLE */
};

static const char *active_cmds = "";
static uint32_t cmd_idx = 0U;
static uint32_t cur_test = 0U;
static int sent_decoder_ch = 0;

/* Supplies scripted characters to main.s in place of manual ITM input */
char readChar(void)
{
    if (!sent_decoder_ch)           /* First readChar() call in each run returns '2' or '3' */
    {
        sent_decoder_ch = 1;
        return test_cases[cur_test].decoder_ch;
    }
    if (active_cmds[cmd_idx] != '\0') /* Subsequent calls read error count and positions */
    {
        return active_cmds[cmd_idx++];
    }
    return '0';
}

/* Called from main.s to copy current test case's binary message into message[] */
void apply_test_message(void)
{
    uint32_t i;
    const bch_test_case_t *tc = &test_cases[cur_test];
    for (i = 0U; i < tc->k_bits; i++)
    {
        message[i] = tc->msg_bin[i];
    }
}

/* Executes all test cases sequentially and prints an 'end' footer */
void run_all_bch_tests(void)
{
    const uint32_t num_tests = sizeof(test_cases) / sizeof(test_cases[0]);

    for (cur_test = 0U; cur_test < num_tests; cur_test++)
    {
        sendChar('\n');
        sendChar('#');
        sendChar((int)('1' + cur_test));
        sendChar('\n');

        sent_decoder_ch = 0;
        active_cmds = test_cases[cur_test].input_cmds;
        cmd_idx = 0U;
        (void)main();
    }

    sendChar('\n');
    sendChar('e');
    sendChar('n');
    sendChar('d');
    sendChar('\n');
}