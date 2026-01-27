# Artificial stress tests

To verify the performance of NxN compiler, files with Millions of lines of code must be compiled.
We do not have such large files, thus they must be created artificially, and tested with profiling tools.

The stress test example files will *never* be uploaded to github, thus the `tests/` directory will remain empty forever, and will be *.gitignore*d.

It is expected that developers will use the scripts provided in the `utils/` directory to generate the files, then compile them with NxN's latest compiler to profile its performance.

