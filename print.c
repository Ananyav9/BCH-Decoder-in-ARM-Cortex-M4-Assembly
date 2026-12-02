#include "ARMCM4.h"
#include <stdio.h>
#include <stdint.h>
#include <string.h>
#include <math.h>
volatile int32_t ITM_RxBuffer = ITM_RXBUFFER_EMPTY;

#ifndef AUTOMATED_TB
char readChar(void)
{
    char x = 0;
    while (ITM_CheckChar() == 0) {}
    x = ITM_ReceiveChar();
    return x;
}
#endif

void printFloat(int a)
{
	 //float a1=*((float*) &a) ;
	float a1 ;
	 char Msg1[64];
	 char *ptr;
	 memcpy(&a1, &a, sizeof(a1));
	 //sprintf(Msg1, "%f", a1);
	 snprintf(Msg1, sizeof(Msg1), "%.9f", a1);
	
	 ptr = Msg1 ;
   while(*ptr != '\0')
   {
      ITM_SendChar(*ptr);
      ++ptr;
   } 
	ITM_SendChar(',');
	ITM_SendChar('\n');	
}

void printMsg(const int a)
{
    char Msg[100];
    char *ptr;

    sprintf(Msg, "\n%x", a);
    ptr = Msg;

    while (*ptr != '\0')
    {
        ITM_SendChar(*ptr);
        ++ptr;
    }
}

void sendChar(int ch)
{
    ITM_SendChar((uint32_t)ch);
}

