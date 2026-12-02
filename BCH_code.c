
#include <stdio.h>

int gf_exp[30];
int gf_log[16];

/* GF(16) INITIALIZATION
   Primitive polynomial: x^4 + x + 1*/

void gf_init()
{
    int i, x;

    x = 1;

    for (i = 0; i < 15; i++)
    {
        gf_exp[i] = x;
        gf_log[x] = i;

        x = x << 1;

        if (x & 16)
            x = x ^ 0x13;
    }

    for (i = 15; i < 30; i++)
        gf_exp[i] = gf_exp[i - 15];
}

// GF(16) MULTIPLICATION

int gf_mul(int a, int b)
{
    if (a == 0 || b == 0)
        return 0;

    return gf_exp[gf_log[a] + gf_log[b]];
}

// GF(16) DIVISION

int gf_div(int a, int b)
{
    int p;

    if (a == 0)
        return 0;

    if (b == 0)
        return 0;

    p = gf_log[a] - gf_log[b];

    if (p < 0)
        p = p + 15;

    return gf_exp[p];
}

// ALPHA POWER

int alpha_pow(int p)
{
    p = p % 15;

    if (p < 0)
        p = p + 15;

    return gf_exp[p];
}

/* SYNDROME CALCULATION
   S1, S2, ... S(2t)
   
   Codeword index 0 = x^14
   Codeword index 14 = x^0*/

void calculate_syndromes(int word[], int nsym,
                         int syndrome[])
{
    int i, j, s, power;

    for (j = 1; j <= nsym; j++)
    {
        s = 0;

        for (i = 0; i < 15; i++)
        {
            if (word[i] == 1)
            {
                power = (j * (14 - i)) % 15;

                s = s ^ alpha_pow(power);
            }
        }

        syndrome[j - 1] = s;
    }
}

/* BERLEKAMP-MASSEY ALGORITHM

   Finds error locator polynomial:

   Lambda(x) = 1 + C1*x + C2*x^2 + ... */

int berlekamp_massey(int syndrome[], int nsym,
                     int C[])
{
    int B[7], T[7];
    int L, m, b;
    int n, i, d, coef;

    for (i = 0; i < 7; i++)
    {
        C[i] = 0;
        B[i] = 0;
    }

    C[0] = 1;
    B[0] = 1;

    L = 0;
    m = 1;
    b = 1;

    for (n = 0; n < nsym; n++)
    {
        d = syndrome[n];

        for (i = 1; i <= L; i++)
            d = d ^ gf_mul(C[i], syndrome[n - i]);

        if (d == 0)
        {
            m++;
        }
        else
        {
            for (i = 0; i < 7; i++)
                T[i] = C[i];

            coef = gf_div(d, b);

            for (i = 0; i + m <= nsym; i++)
            {
                C[i + m] = C[i + m] ^
                           gf_mul(coef, B[i]);
            }

            if (2 * L <= n)
            {
                L = n + 1 - L;

                for (i = 0; i < 7; i++)
                    B[i] = T[i];

                b = d;
                m = 1;
            }
            else
            {
                m++;
            }
        }
    }

    return L;
}

/*  CHIEN SEARCH

   Finds roots of error locator
   polynomial.

   Returns number of error positions.*/

int chien_search(int C[], int L, int error_pos[])
{
    int p, i;
    int z, power, value;
    int count;

    count = 0;

    for (p = 0; p < 15; p++)
    {
        z = alpha_pow(15 - p);

        value = 0;
        power = 1;

        for (i = 0; i <= L; i++)
        {
            value = value ^ gf_mul(C[i], power);

            power = gf_mul(power, z);
        }

        if (value == 0)
        {
            error_pos[count] = 14 - p;
            count++;
        }
    }

    return count;
}

// MAIN PROGRAM

int main()
{
    int choice;
    int k, r, max_errors, nsym;

    int message[7] = {0};
    int codeword[15] = {0};
    int received[15] = {0};
    int corrected[15] = {0};

    int generator[11] = {0};

    int g1[9] = {1,1,1,0,1,0,0,0,1};

    int g2[11] = {1,0,1,0,0,1,1,0,1,1,1};

    int temp[15] = {0};
    int used[15] = {0};

    int syndrome[6] = {0};
    int C[7] = {0};
    int error_pos[6] = {0};

    int n, i, j, pos;
    int L, count;
    int zero_syndrome;
    int success;

    gf_init();

    printf("\nBCH ENCODER AND DECODER\n");
    printf("-----------------------\n");

    //STEP 1: SELECT BCH CODE

    printf("\nChoose BCH decoder:\n");
    printf("1. BCH (15,7) - 2 error correction\n");
    printf("2. BCH (15,5) - 3 error correction\n");

    printf("\nEnter choice: ");
    scanf("%d", &choice);

    if (choice == 1)
    {
        k = 7;
        r = 8;
        max_errors = 2;
        nsym = 4;

        for (i = 0; i <= r; i++)
            generator[i] = g1[i];

        printf("\nSelected BCH (15,7)\n");
    }
    else if (choice == 2)
    {
        k = 5;
        r = 10;
        max_errors = 3;
        nsym = 6;

        for (i = 0; i <= r; i++)
            generator[i] = g2[i];

        printf("\nSelected BCH (15,5)\n");
    }
    else
    {
        printf("\nInvalid choice!\n");
        return 0;
    }

    // STEP 2: ENTER MESSAGE

    printf("\nEnter %d-bit message:\n", k);

    for (i = 0; i < k; i++)
    {
        scanf("%d", &message[i]);

        if (message[i] != 0 && message[i] != 1)
        {
            printf("Invalid binary input!\n");
            return 0;
        }
    }

    // STEP 3: SYSTEMATIC ENCODING

    for (i = 0; i < k; i++)
        temp[i] = message[i];

    // Polynomial division using XOR

    for (i = 0; i < k; i++)
    {
        if (temp[i] == 1)
        {
            for (j = 0; j <= r; j++)
                temp[i + j] ^= generator[j];
        }
    }

    // Construct codeword

    for (i = 0; i < k; i++)
        codeword[i] = message[i];

    for (i = k; i < 15; i++)
        codeword[i] = temp[i];

    printf("\nOriginal message: ");

    for (i = 0; i < k; i++)
        printf("%d", message[i]);

    printf("\nGenerated BCH codeword: ");

    for (i = 0; i < 15; i++)
        printf("%d", codeword[i]);

    printf("\n");

    // STEP 4: COPY CODEWORD

    for (i = 0; i < 15; i++)
        received[i] = codeword[i];

    // STEP 5: ENTER ERRORS

    printf("\nEnter number of errors to introduce: ");
    scanf("%d", &n);

    if (n < 0 || n > 15)
    {
        printf("Invalid number of errors!\n");
        return 0;
    }

    if (n > max_errors)
    {
        printf("\nNumber of errors exceeds correction capability!\n");
        return 0;
    }

    printf("\nEnter error positions (1 to 15):\n");
    printf("Position 1 = Rightmost bit\n");
    printf("Position 15 = Leftmost bit\n");

    for (i = 0; i < n; i++)
    {
        printf("Position %d: ", i + 1);
        scanf("%d", &pos);

        if (pos < 1 || pos > 15)
        {
            printf("Invalid position! Try again.\n");
            i--;
            continue;
        }

        if (used[pos - 1] == 1)
        {
            printf("Position already entered! Try again.\n");
            i--;
            continue;
        }

        used[pos - 1] = 1;

        // Right-to-left position conversion

        received[15 - pos] ^= 1;
    }

    // STEP 6: DISPLAY RECEIVED WORD

    printf("\nReceived codeword: ");

    for (i = 0; i < 15; i++)
        printf("%d", received[i]);

    printf("\n");

    // STEP 7: CALCULATE SYNDROMES

    calculate_syndromes(received, nsym, syndrome);

    printf("\nSYNDROME VALUES\n");
    printf("---------------\n");

    zero_syndrome = 1;

    for (i = 0; i < nsym; i++)
    {
        printf("S%d = %X\n", i + 1, syndrome[i]);

        if (syndrome[i] != 0)
            zero_syndrome = 0;
    }

    if (zero_syndrome)
        printf("\nAll syndromes are zero.\n");
    else
        printf("\nNon-zero syndromes detected!\n");

    // STEP 8: CHECK CORRECTION CAPABILITY

    if (n > max_errors)
    {
        printf("\nDECODING RESULT\n");
        printf("----------------\n");

        printf("Number of errors: %d\n", n);
        printf("Maximum correctable errors: %d\n", max_errors);

        printf("Error correction NOT performed.\n");

        printf("\nReceived codeword remains: ");

        for (i = 0; i < 15; i++)
            printf("%d", received[i]);

        printf("\n\nOriginal input message: ");

        for (i = 0; i < k; i++)
            printf("%d", message[i]);

        printf("\n");
        printf("The original message is shown for comparison only.\n");

        return 0;
    }

    // STEP 9: BERLEKAMP-MASSEY

    if (zero_syndrome)
    {
        printf("\nNo errors detected by syndrome calculation.\n");

        for (i = 0; i < 15; i++)
            corrected[i] = received[i];

        success = 1;
        count = 0;
    }
    else
    {
        L = berlekamp_massey(syndrome, nsym, C);

        printf("\nERROR LOCATOR POLYNOMIAL\n");
        printf("------------------------\n");

        printf("Degree L = %d\n", L);

        for (i = 0; i <= L; i++)
            printf("C%d = %X\n", i, C[i]);

        // STEP 10: CHIEN SEARCH

        count = 0;
        success = 0;

        if (L > 0 && L <= max_errors)
        {
            count = chien_search(C, L, error_pos);

            printf("\nCHIEN SEARCH RESULTS\n");
            printf("--------------------\n");

            printf("Number of roots found = %d\n", count);

            if (count == L)
            {
                for (i = 0; i < count; i++)
                {
                    printf("Error at position %d\n",
                           15 - error_pos[i]);
                }

                // STEP 11: CORRECT ERRORS

                for (i = 0; i < 15; i++)
                    corrected[i] = received[i];

                for (i = 0; i < count; i++)
                    corrected[error_pos[i]] ^= 1;

                // STEP 12: VERIFY CORRECTION

                calculate_syndromes(corrected, nsym, syndrome);

                success = 1;

                for (i = 0; i < nsym; i++)
                {
                    if (syndrome[i] != 0)
                        success = 0;
                }
            }
        }
    }

    // STEP 13: FINAL OUTPUT

    printf("\n============================\n");
    printf("       FINAL OUTPUT\n");
    printf("============================\n");

    if (success)
    {
        printf("\nError correction SUCCESSFUL!\n");

        printf("\nCorrected codeword: ");

        for (i = 0; i < 15; i++)
            printf("%d", corrected[i]);

        printf("\n");

        printf("\nRecovered original message: ");

        for (i = 0; i < k; i++)
            printf("%d", corrected[i]);

        printf("\n");

        printf("\nOriginal input message: ");

        for (i = 0; i < k; i++)
            printf("%d", message[i]);

        printf("\n");

        printf("\nFinal verification syndromes:\n");

        for (i = 0; i < nsym; i++)
            printf("S%d = %X\n", i + 1, syndrome[i]);

        printf("\nAll syndromes are zero after correction.\n");
    }
    else
    {
        printf("\nERROR CORRECTION FAILED!\n");

        printf("Unable to locate and correct all errors.\n");

        printf("\nReceived codeword: ");

        for (i = 0; i < 15; i++)
            printf("%d", received[i]);

        printf("\n");

        printf("\nOriginal input message (for comparison): ");

        for (i = 0; i < k; i++)
            printf("%d", message[i]);

        printf("\n");
    }

    return 0;
}
