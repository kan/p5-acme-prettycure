use v5.44;
use utf8;
use experimental qw(class);

# A fairy: the partner of a girl (`fairy` of the girl in Acme::PrettyCure::Data), or a fairy of a whole
# team (`fairies` of the series).
class Acme::PrettyCure::Fairy;

field $name :param :reader;

# The name of the girl she is the partner of (Acme::PrettyCure::Girl::<name>), or undef.
field $partner :param :reader = undef;

1;
