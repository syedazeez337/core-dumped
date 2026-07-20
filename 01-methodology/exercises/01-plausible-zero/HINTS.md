# Hints

Read one. Go back to the code. Only come back if you are still stuck.

---

## Hint 1

The schedule is built from three inputs. Two of them are set in
`apply_operator_settings`. Count them.

---

## Hint 2

`base_delay_ms` is never assigned anywhere in the program.

So what is `delay` on the first loop iteration, and what does `delay *= 2` do
to that value on every iteration after?

---

## Hint 3

You are compiling with `-std=c++26`. That flag changes what an uninitialized
read means.

Under C++26, reading an uninitialized automatic variable is erroneous
behaviour, not undefined behaviour. GCC gives it a fixed value, which in
practice is zero. That is why the output is a tidy column of zeros rather than
obvious garbage.

Compile the same file with `-std=c++17` and run it again. The value you get
back is the one the old rules gave you, and it is much easier to recognize as
wrong.
