#let meta = (
  title: "Butterflies and Rings",
  date: "12-31-26",
  summary: "To cap of the year, coverage of some simple FFT approaches.",
)

#import "../layout/page.typ": hr

If you know me, you know I dig the Fourier transform. It seems to be an endless
vein of insight, and I every time I think I have understood it exhaustively, I
am humbled as I discover more. This post is about discretization in time and
frequency, two approaches to organizing the _Fast Fourier Transform_ (an
efficient algorithm to compute the Fourier transform).

#hr

= Boilerplate Routines

This post will use
#link("https://www.gnu.org/software/mit-scheme/")[MIT/GNU-Scheme], a
light-weight implementation of the Scheme programming language. I ported the
interpreter to
#link("https://github.com/RobertCrummett/mit-scheme-windows.git")[Windows] and
#link("https://github.com/RobertCrummett/mit-scheme-macos.git")[Apple Silicon];
these projects may interest you. I would encourage the reader to simply
understand the syntax; running these codes is less relevant.

```lisp
;;; Boilerplate

(define (iota n)
  "The list (0 1 ... n-1)."
  (letrec ((build (lambda (i)
                    (if (= i n) '() (cons i (build (+ i 1)))))))
    (build 0)))

(define (take n xs)
  "The first N elements of XS."
  (if (or (= n 0) (null? xs))
    '()
    (cons (car xs) (take (- n 1) (cdr xs)))))

(define (drop n xs)
  "XS without its first N elements."
  (if (= n 0) xs (drop (- n 1) (cdr xs))))
```

= Discrete Fourier Transform

The discrete Fourier transform can be cast as a matrix multiplication,

$ X_k = sum_(n=0)^(N-1) x_n W_N^(k n), $

where $W_N = exp(-2 pi i slash N)$ is the primitive $N$th root of unity.
More commonly, $W_N$ is called a twiddle factor. It is so called "root of
unity" because $W_N^N = 1$. Here is an implementation we can think about:

```lisp
(define pi 3.14159265358979323846)

(define (twiddle n k)
  "Computes the twiddle factor W_N^k = exp(-2 pi i k / N), the kernel of the DFT."
  (let ((theta (* -2 pi (/ k n))))
    (make-rectangular (cos theta) (sin theta))))

;;; Reference Discrete Fourier Transform

(define (dft xs)
  "Discrete Fourier Transform (DFT).
  DFT has complexity O(n^2); useful as reference only."
  (let ((n (length xs)))
    (map (lambda (k)
           (letrec ((go (lambda (m acc)
                          (if (= m n)
                            acc
                            (go (+ m 1)
                                (+ acc (* (list-ref xs m)
                                          (twiddle n (* k m)))))))))
             (go 0 0))) ; Increments m from 0 to n. Iterations independent of k.
         (iota n))))    ; Map over n elements.
```

This implementation is $O(n^2)$. Each call to `go` costs `n` operations (since
`m` is incremented linearly each recursive call) and there are `n` calls to `go`
mapping over `(iota n)`. This is the baseline.

= Discretization in Time

The Fast Fourier Transform (FFT) is an algorithm to compute the discrete
Fourier transform in $O(n log(n))$ time. Two distinct, related topics are at
hand: _how_ the FFT works, and _why_ the FFT works. These points have been
discussed many times before; yet, were I to too lightly pass over the analytic
_why_ in favor of the algorithmic _how_, I feel I would betray my own
conscious.

In standard fashion, to reduce the complexity of an algorithm from $O(n^2)$
to $O(n log(n))$, we will need to identify a geometric pattern. Our golden ticket
is contained in part in the properties of the twiddle factors.

Examine what occurs if we square a twiddle factor: $W_N^2 = W_(N slash 2)$.
In other words, squaring the primitive $N$th root of unity $W_N$
transforms it into the primitive $(N slash 2)$th root of unity $W_(N slash 2)$,
the building block for the Fourier transform of length $N slash 2$. This is the
essence of the recursion we need to transform a linear
progression into a geometric one.

We will split a dyadic length vector $x$ into two halves. The first half $X_k$
and the second half $X_(k + N slash 2)$, where $k = 0, ..., N slash 2 - 1$.
Consider the first half of the computation.

$ X_k &= sum_(n=0)^(N-1) x_n W_N^(k n) \
      &= sum_(n=0)^(N slash 2 - 1) x_(2 n) W_N^(2 k n)
       + sum_(n=0)^(N slash 2 - 1) x_(2 n + 1) W_N^(2 k n + k) \
      &= sum_(n=0)^(N slash 2 - 1) x_(2 n) W_(N slash 2)^(k n)
       + W_N^k sum_(n=0)^(N slash 2 - 1) x_(2 n + 1) W_(N slash 2)^(k n) \
      &= E_k + W_N^k O_k. $

$E_k$ and $O_k$ are the half-length DFTs over the even and odd elements of $x$,
respectively. Similarly for the second half of the transform is recursively
divided as

$ X_(k + N slash 2) = E_k - W_N^k O_k. $

This idea can be repeated until the base case (an input of length one). This is
why the input $x$ must have a length of a power of two.

```lisp
(define (evens xs)
  "The subsequence at even indices: x_0, x_2, x_4, ..."
  (if (null? xs) '() (cons (car xs) (evens (cddr xs)))))

(define (odds xs)
  "The subsequence at odd indices: x_1, x_3, x_5, ..."
  (if (or (null? xs) (null? (cdr xs)))
    '()
    (cons (cadr xs) (odds (cddr xs)))))

(define (combine n e o)
  "The butterfly, as one tail-recursive step.
  E and O are equal-length lists of half-size DFTs. Returns a pair
  (first-half second-half) of output lists."
  (letrec ((go (lambda (k e o first second)
                 (if (null? e)
                   (cons (reverse first) (reverse second))
                   (let ((w (* (twiddle n k) (car o))))
                     (go (+ k 1) (cdr e) (cdr o)
                         (cons (+ (car e) w) first)
                         (cons (- (car e) w) second)))))))
    (go 0 e o '() '())))

(define (power-of-two? n)
  "Is N a positive power of two?"
  (letrec ((go (lambda (m)
                 (cond ((= m 1) #t)
                       ((odd? m) #f)
                       (else (go (quotient m 2)))))))
    (go n)))

(define (require-power-of-two n)
  (unless (and (integer? n) (positive? n) (power-of-two? n))
    (error "Length must be a positive power of two" n)))

(define (fft-dit xs)
  "Fast Fourier transform (FFT). Discretized in time."
  (let ((n (length xs)))
    (require-power-of-two n)
    (if (= n 1)
      xs
      (let ((parts (combine n (fft-dit (evens xs)) (fft-dit (odds xs)))))
        (append (car parts) (cdr parts))))))
```

In `fft-dit`, the outer loop is the geometric one. We divide the input length by
half by invoking `evens` and `odds`, and recuse until `(= n 1)`. The `combine`
step is linear in the length of the input.

= Discretization in Frequency

In discretization in time, the input $x$ is split into even and odd indices and
the output $X$ is returned in halves. Discretization in frequency flips this
symmetry: the input $x$ is split the input into its first and second halves,
and output $X$ is returned in sequences of even and odd indices.

We can show this analytically. Splitting the summation at $N slash 2$ gives

$ X_k &= sum_(n=0)^(N slash 2 - 1) x_n W_N^(k n)
       + sum_(n=0)^(N slash 2 - 1) x_(n + N slash 2) W_N^(k (n + N slash 2)) \
      &= sum_(n=0)^(N slash 2 - 1) (x_n + (-1)^k x_(n + N slash 2)) W_N^(k n), $

where we used the fact that $W_N^(N slash 2) = exp(-pi i) = -1$, so
$W_N^(k N slash 2) = (-1)^k$.

The sign flip $(-1)^k$ immediately separates the even and odd output indices.
Let $k = 2m$ and $k = 2m + 1$ for $m = 0, dots, N slash 2 - 1$,

$ X_(2m) &= sum_(n=0)^(N slash 2 - 1) (x_n + x_(n + N slash 2)) W_(N slash 2)^(m n), \
  X_(2m + 1) &= sum_(n=0)^(N slash 2 - 1) (x_n - x_(n + N slash 2)) W_N^n W_(N slash 2)^(m n). $

Each expression is now a half-length DFT. Unlike DIT, where we recurse first and
apply the butterfly during recombination, here we compute the `sums` and
twiddled `diffs` *before* recursing, and simply `interleave` the even and odd
results on the way back up.

```lisp
(define (zip f xs ys)
  "Apply F elementwise to two lists of the same length."
  (if (null? xs)
    '()
    (cons (f (car xs) (car ys)) (zip f (cdr xs) (cdr ys)))))

(define (zip3 f xs ys zs)
  "Apply F elementwise to three lists of the same length."
  (if (null? xs)
    '()
    (cons (f (car xs) (car ys) (car zs))
          (zip3 f (cdr xs) (cdr ys) (cdr zs)))))

(define (interleave xs ys)
  "Weave two equal-length lists: x0 y0 x1 y1 ..."
  (if (null? xs)
    '()
    (cons (car xs) (cons (car ys) (interleave (cdr xs) (cdr ys))))))

(define (fft-dif xs)
  "Fast Fourier transform (FFT). Discretized in frequency."
  (let ((n (length xs)))
    (require-power-of-two n)
    (if (= n 1)
      xs
      (let* ((half (quotient n 2))
             (first (take half xs))
             (second (drop half xs))
             (sums (zip + first second))
             (diffs (zip3 (lambda (a b w) (* (- a b) w))
                          first second
                          (map (lambda (k) (twiddle n k)) (iota half))))
             (even-out (fft-dif sums))
             (odd-out (fft-dif diffs)))
        (interleave even-out odd-out)))))
```

Again, this algorithm is $O(n log(n))$. `zip`, `zip3`, and `interleave` are
linear in there arguments. The routines `take` and `drop` perform the geometric
sequence length reduction.

= Rings (& Number Theoretic Transforms)

TO BE WRITTEN
