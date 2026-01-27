#include <stddef.h>
#include <stdio.h>
#include <stdlib.h>

void test1(void) {
	const size_t NUMFUNC = 1000;
	const size_t NUMSTMT = 1000;
	for (size_t i = 0; i < NUMFUNC; i++) {
		printf("fn F%zu() {\n", i);
		for (size_t j = 0; j < NUMSTMT; j++) {
			printf("\tlet x%zu = %zu;\n", j, j);
		}
		printf("}\n\n");
	}
}

int main(int argc, char ** argv) {
	if (argc != 2) {
		fprintf(stderr, "Usage: generateStressTests <TEST-NUMBER>\n");
		fprintf(stderr, "Provide the test number to be generated.\n");
		exit(EXIT_FAILURE);
	}
	const size_t choice = (size_t)atoi(argv[1]);

	switch (choice) {
	case 1:
		test1();
		break;
	default:
		break;
	}

	return 0;
}
