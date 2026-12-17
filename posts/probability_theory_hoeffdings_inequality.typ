#let meta = (
  title: "Probability Theory — Hoeffding's Inequality",
  date: "12-7-26",
  summary: "This just so happened to come up in research the other day.",
)

#import "../theme.typ": hr

The Hoeffding's lemma came up in my research a couple weeks ago. While
I was familiar by name, I was not familiar by experience; this
is a more and more familiar feeling as agentic AI creeps deeper into
my research workflows. It seems to accelerate exposure, not experience.

Anyways, Hoeffding's lemma and inequality concern almost surely bounded
random variables, $a_i <= X_i <= b_i$. 

= The Inequality

$ M_(X)(s) <= e^((s^2 (b - a)^2) slash 8) $

$M_(X)(s) = bb(E)[e^(s X)]$ is the moment generating function of $X$. Since we
assume $X$ is bounded, and because it is on a measure space of total measure
one, all moments (and therefore moment generating functions) are guaranteed to
exist.

This proof leverages logarithm moment generating functions

$ psi_(X - bb(E) X)(s) = log bb(E)[ e^(s (X - bb(E) X)) ]. $

These functions are also known as cumulant generating functions. We can allow
$bb(E) X = 0$ without loss of generality below. Taking a Taylor expansion
around $s = 0$

$ psi_(X)(s) = psi_(X)(0) + s psi'_(X)(0) + s^2 / 2 psi''_(X)(c), $

where $c$ is some point in between $0$ and $s$. The last term on the right hand
side is called the remainder term of the Taylor expansion. Notice that

$ psi_(X)(0) = log 1 = 0 quad "and" quad psi'_(X)(0) = 0 $

so that the Taylor expansion is equal to the second order remainder,

$ psi_(X)(s) = s^2 / 2 psi''_(X)(c). $

Now we invoke another ineqality: the variance of a bounded random variable
is always less than or equal to $(b - a)^2 slash 4$. I prove this below. I do
not get the impression that it is a very difficult proof, but it took me a long
time to get right.

So we can construct an inequality

$ psi_(X)(s) = s^2 / 2 psi''_(X)(c) <= s^2 / 2 (b-a)^2 / 4, $

which holds for any choice of $c$. Finally exponentiating both sides, we
achieve an upper bound on the moment generating function of $X$,

$ M_(X)(s) <= e^((s^2 (b - a)^2) slash 8) $

also known as Hoeffding's inequality. $quad qed$

#hr

#let Var = math.op("Var") /* variance operator */

Here is a proof that a random variable $X$, which is bounded (i.e.,
$a <= X <= b$ almost surely), has a variance bounded by $(b - a)^2 slash 4$.
I will leverage the airthmetic-geometric mean inequality, and a nice
algebraic relationship. The relationship is kind of adhoc looking, but
it is kind of nice in my opinion.

Here is the relationship: notice that $(b - X)(X - a) >= 0$ for all $X$,
since it is bounded. Expectations preserve inequalities, so
$bb(E)[(b - X)(X - a)] >= 0$. Expanding the LHS and completing the square
yields $(b - mu)(mu - a) >= Var(X)$, where $mu = bb(E)[X]$.

Application of the arithmetic-geometric mean inequality yields the desired
upper bound: $(b-a)^2 slash 4 >= (b - mu)(mu - a) >= Var(X)$ almost surely.
So the key to this proof is recognition of the first relationship for the
bounded random variable: $(b - X)(X - a) >= 0$ almost surely. I struggled
for days and could not get it, but now that I see it, it makes sense to me.
