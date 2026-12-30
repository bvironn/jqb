# Every mathematical builtin over edge values and a pseudorandom sample, one line each.
def show(f): try (f | tojson) catch .;
def edges: 0, -0, 1, -1, 0.5, -0.5, 1.5, 2.5, -2.5, 3, 10, 100, 170.5, 171.7, 710, -745.2, 1e-320, 1e-300, 1e300, 1.7976931348623157e308,
  2147483647, 2147483648, -2147483649, 9007199254740993, 1e17, infinite, -infinite, nan;
def sample: [range(400)] | .[] | ((. * 7919 + 13) % 10007) as $n | ($n / 10007 - 0.5) * ([1, 4, 30, 700, 1e-5, 1e9][. % 6]);
def one: "\(.) floor \(show(floor)) sqrt \(show(sqrt)) ceil \(show(ceil)) round \(show(round)) trunc \(show(trunc)) fabs \(show(fabs))",
  "\(.) exp \(show(exp)) exp2 \(show(exp2)) exp10 \(show(exp10)) expm1 \(show(expm1)) log \(show(log)) log2 \(show(log2)) log10 \(show(log10)) log1p \(show(log1p))",
  "\(.) sin \(show(sin)) cos \(show(cos)) tan \(show(tan)) asin \(show(asin)) acos \(show(acos)) atan \(show(atan))",
  "\(.) sinh \(show(sinh)) cosh \(show(cosh)) tanh \(show(tanh)) asinh \(show(asinh)) acosh \(show(acosh)) atanh \(show(atanh))",
  "\(.) cbrt \(show(cbrt)) rint \(show(rint)) nearbyint \(show(nearbyint)) logb \(show(logb)) erf \(show(erf)) erfc \(show(erfc))",
  "\(.) lgamma \(show(lgamma)) tgamma \(show(tgamma))",
  "\(.) j0 \(show(j0)) j1 \(show(j1)) y0 \(show(y0)) y1 \(show(y1)) frexp \(show(frexp)) modf \(show(modf))",
  "\(.) \(show(gamma)) \(show(significand)) \(show(lgamma_r)) \(show(drem(.; 1))) \(show(scalb(.; 1)))";
def two($x; $y): "\($x) \($y) pow \(show(pow($x; $y))) atan2 \(show(atan2($x; $y))) fmin \(show(fmin($x; $y))) fmax \(show(fmax($x; $y))) fmod \(show(fmod($x; $y))) hypot \(show(hypot($x; $y)))",
  "\($x) \($y) copysign \(show(copysign($x; $y))) fdim \(show(fdim($x; $y))) nextafter \(show(nextafter($x; $y))) nexttoward \(show(nexttoward($x; $y))) remainder \(show(remainder($x; $y)))",
  "\($x) \($y) ldexp \(show(ldexp($x; $y))) scalbln \(show(scalbln($x; $y))) jn \(if $x | fabs < 1000 and (isnan | not) then show(jn($x; $y)), show(yn($x; $y)) else "slow" end) fma \(show(fma($x; $y; 0.1)))";
(edges, sample | one),
(edges as $x | edges as $y | two($x; $y)),
([sample] as $s | range(399) as $i | two($s[$i]; $s[$i + 1])),
("a", null, [1] | show(sin), show(frexp), show(pow(.; 1)), show(pow(1; .)), show(fma(1; 1; .)))
