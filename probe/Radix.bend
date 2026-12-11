import Base
import ../Radix.bend as R

# Radix's round trips on every byte (alone and in threes, so each of base
# 64's tails is met), RFC 4648's examples, and what the strict decoder
# refuses; prints "radix ok" or what failed.

def rp.bytes(+n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      0 <> acc
    case 1n+p:
      rp.bytes(p, U32.from_nat(1n+p) <> acc)

def rp.eqb(a: List<&2, U32>, b: List<&2, U32>) -> Bool:
  match a b:
    case Nil{} Nil{}:
      True{}
    case Con{+x, xs} Con{+y, ys}:
      U32.is_eq(x, y) && rp.eqb(xs, ys)
    case x y:
      False{}

def rp.back(+bs: List<&2, U32>, m: Maybe<&2, List<&2, U32>>) -> Bool:
  match m:
    case None{}:
      False{}
    case Some{cs}:
      rp.eqb(bs, cs)

def rp.round(+bs: List<&2, U32>) -> Bool:
  rp.back(bs, R.rx.unhex(R.rx.hex(bs))) && (rp.back(bs, R.rx.unb64(R.rx.b64(False{}, True{}, bs)))
    && (rp.back(bs, R.rx.unb64(R.rx.b64(True{}, False{}, bs))) && rp.back(bs, R.rx.unb64(R.rx.b64(True{}, True{}, bs)))))

# every prefix of every suffix up to 3 bytes long
def rp.all(bs: List<&2, U32>) -> Bool:
  match bs:
    case Nil{}:
      True{}
    case Con{+a, +t}:
      rp.round([a]) && (rp.round(List.take(&2, U32, a <> t, 2n)) && (rp.round(List.take(&2, U32, a <> t, 3n)) && rp.all(t)))

def rp.utf(s: String) -> List<&2, U32>:
  match s:
    case SNil{}:
      []
    case SCon{Chr{c}, t}:
      c <> rp.utf(t)

def rp.rfc(s: String, +want: String) -> Bool:
  String.eq(R.rx.b64(False{}, True{}, rp.utf(s)), want)

# n bytes counting 0..255 over and over, as a loop
def rp.many(+n: Nat, acc: List<&2, U32>) -> List<&2, U32>:
  match n:
    case 0n:
      acc
    case 1n+p:
      rp.many(p, U32.and(U32.from_nat(p), 255) <> acc)

# whether two byte lists are the same (a loop)
def rp.same(a: List<&2, U32>, b: List<&2, U32>, +ok: Bool) -> Bool:
  match a b:
    case Nil{} Nil{}:
      ok
    case Con{+x, xs} Con{+y, ys}:
      rp.same(xs, ys, ok && U32.is_eq(x, y))
    case x y:
      False{}

def rp.same.of(+bs: List<&2, U32>, m: Maybe<&2, List<&2, U32>>) -> Bool:
  match m:
    case None{}:
      False{}
    case Some{cs}:
      rp.same(bs, cs, True{})

# the encoders on 300 000 bytes, by length (2 digits a byte; 4 characters
# each 3), and the decoders reading them back: a page runs them in a
# browser, on a phone's small stack
def rp.long() -> Bool:
  +bs = rp.many(300000n, [])
  +odd = rp.many(299999n, [])
  U32.is_eq(U32.from_nat(String.length(R.rx.hex(bs))), 600000)
    && (U32.is_eq(U32.from_nat(String.length(R.rx.b64(False{}, True{}, bs))), 400000)
    && (rp.same.of(bs, R.rx.unhex(R.rx.hex(bs))) && (rp.same.of(bs, R.rx.unb64(R.rx.b64(True{}, False{}, bs)))
    && rp.same.of(odd, R.rx.unb64(R.rx.b64(False{}, True{}, odd))))))


# rx.unb64.strict: what base64-bytestring's `decode` reads back (padded
# encodings, every tail) and what it refuses
def rp.none(m: Maybe<&2, List<&2, U32>>) -> Bool:
  match m:
    case None{}:
      True{}
    case Some{x}:
      False{}

def rp.strict.round(+bs: List<&2, U32>) -> Bool:
  rp.back(bs, R.rx.unb64.strict(R.rx.b64(False{}, True{}, bs)))

def rp.strict.all(bs: List<&2, U32>) -> Bool:
  match bs:
    case Nil{}:
      True{}
    case Con{+a, +t}:
      rp.strict.round([a]) && (rp.strict.round(List.take(&2, U32, a <> t, 2n)) && (rp.strict.round(List.take(&2, U32, a <> t, 3n)) && rp.strict.all(t)))


# every text refused
def rp.refused(ss: List<&2, String>) -> Bool:
  match ss:
    case Nil{}:
      True{}
    case Con{s, t}:
      rp.none(R.rx.unb64.strict(s)) && rp.refused(t)

def rp.strict() -> Bool:
  rp.strict.all(rp.bytes(255n, [])) && (rp.back([], R.rx.unb64.strict("")) && (rp.back([102], R.rx.unb64.strict("Zg==")) && (rp.back([251, 255, 191], R.rx.unb64.strict("+/+/"))
    && rp.refused(["Zg", "Zm8", "Zh==", "Zm9=", "Zg=a", "Z===", "Zm9v\n", "Zm-v", "Zm_v", "Zg==Zg==", "Z", "=Zg="]))))

def report() -> String:
  Bool.pick(String, rp.long(), "long ok", "long WRONG")

def main() -> String:
  Bool.pick(String, rp.all(rp.bytes(255n, [])) && rp.round(rp.bytes(255n, []))
    && (rp.rfc("", "") && (rp.rfc("f", "Zg==") && (rp.rfc("fo", "Zm8=") && (rp.rfc("foo", "Zm9v") && (rp.rfc("foob", "Zm9vYg==")
    && (rp.rfc("fooba", "Zm9vYmE=") && rp.rfc("foobar", "Zm9vYmFy")))))) && rp.strict()),
    "radix ok", "radix WRONG")
