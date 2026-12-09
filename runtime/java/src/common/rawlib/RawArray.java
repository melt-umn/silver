package common.rawlib;

import common.ConsCell;
import common.NodeFactory;
import common.OriginContext;
import common.Thunk;
import common.Util;
import common.exceptions.SilverError;
import common.javainterop.ConsCellCollection;

/**
 * The implementation of silver:util:array.
 *
 * <p>An array is an Object[] in which each slot holds either an element or a Thunk that evaluates
 * to that element, like the head of a {@link ConsCell}. The length never changes, and the only
 * write to a slot after the method that allocated the array has returned is {@link #index}
 * replacing a Thunk with the value it evaluated to.
 *
 * <p>Methods that call a Silver function are given the OriginContext of the Silver function
 * that called them, so that origins are tracked as if they were written in Silver.
 */
public final class RawArray {

	// fromList :: (Array<a> ::= [a])
	public static Object[] fromList(ConsCell l) {
		final Object[] ret = new Object[l.length()];
		int i = 0;
		for(ConsCell c = l; !c.nil(); c = c.tail()) {
			// ConsCell has no way to get at an unevaluated head, so defer the call to head().
			final ConsCell cell = c;
			ret[i++] = new Thunk<Object>(() -> cell.head());
		}
		return ret;
	}

	// tabulate :: (Array<a> ::= Integer  (a ::= Integer))
	public static Object[] tabulate(final OriginContext ctx, int n, final NodeFactory<?> f) {
		final Object[] ret = new Object[Math.max(n, 0)];
		for(int i = 0; i < ret.length; i++) {
			final int index = i;
			ret[i] = new Thunk<Object>(() -> f.invoke(ctx, new Object[]{index}, null));
		}
		return ret;
	}

	// index :: (a ::= Integer  Array<a>)
	public static Object index(int i, Object[] a) {
		if(i < 0 || i >= a.length) {
			throw new SilverError("Requested index " + i + " of an array of length " + a.length + ".");
		}
		return Util.demandIndex(a, i);
	}

	// arrayLength :: (Integer ::= Array<a>)
	public static int length(Object[] a) {
		return a.length;
	}

	// toList :: ([a] ::= Array<a>)
	public static ConsCell toList(Object[] a) {
		ConsCell ret = ConsCell.nil;
		for(int i = a.length - 1; i >= 0; i--) {
			ret = new ConsCell(a[i], ret);
		}
		return ret;
	}

	// map :: (Array<b> ::= (b ::= a)  Array<a>)
	public static Object[] map(final OriginContext ctx, final NodeFactory<?> f, Object[] a) {
		final Object[] ret = new Object[a.length];
		for(int i = 0; i < a.length; i++) {
			final Object elem = a[i];
			ret[i] = new Thunk<Object>(() -> f.invoke(ctx, new Object[]{elem}, null));
		}
		return ret;
	}

	// foldl :: (b ::= (b ::= b a)  b  Array<a>)
	public static Object foldl(OriginContext ctx, NodeFactory<?> f, Object init, Object[] a) {
		Object acc = init;
		for(int i = 0; i < a.length; i++) {
			acc = f.invoke(ctx, new Object[]{acc, a[i]}, null);
		}
		return Util.demand(acc);
	}

	// foldr :: (b ::= (b ::= a b)  b  Array<a>)
	public static Object foldr(OriginContext ctx, NodeFactory<?> f, Object init, Object[] a) {
		Object acc = init;
		for(int i = a.length - 1; i >= 0; i--) {
			acc = f.invoke(ctx, new Object[]{a[i], acc}, null);
		}
		return Util.demand(acc);
	}

	// concatArrays :: (Array<a> ::= [Array<a>])
	public static Object[] concat(ConsCell l) {
		int length = 0;
		for(Object[] a : new ConsCellCollection<Object[]>(l)) {
			length += a.length;
		}
		final Object[] ret = new Object[length];
		int offset = 0;
		for(Object[] a : new ConsCellCollection<Object[]>(l)) {
			System.arraycopy(a, 0, ret, offset, a.length);
			offset += a.length;
		}
		return ret;
	}

	// eqBy :: (Boolean ::= (Boolean ::= a a)  Array<a>  Array<a>)
	public static boolean eqBy(OriginContext ctx, NodeFactory<Boolean> eq, Object[] l, Object[] r) {
		if(l.length != r.length) {
			return false;
		}
		for(int i = 0; i < l.length; i++) {
			if(!eq.invoke(ctx, new Object[]{l[i], r[i]}, null)) {
				return false;
			}
		}
		return true;
	}

	// compareBy :: (Integer ::= (Integer ::= a a)  Array<a>  Array<a>)
	public static int compareBy(OriginContext ctx, NodeFactory<Integer> cmp, Object[] l, Object[] r) {
		final int common = Math.min(l.length, r.length);
		for(int i = 0; i < common; i++) {
			final int c = cmp.invoke(ctx, new Object[]{l[i], r[i]}, null);
			if(c != 0) {
				return c;
			}
		}
		return Integer.compare(l.length, r.length);
	}
}
